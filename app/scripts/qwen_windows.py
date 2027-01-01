"""One shared Windows model per engine, with a private stdin/stdout bridge per viewer. Same frames as voice_server.py.
A missing speaker ends the line without sound and leaves the current backend in use.
"""
import hashlib
import importlib.util
from multiprocessing import AuthenticationError
from multiprocessing.connection import Client, Listener
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading
import time

SHARED = Path(__file__).with_name("voice_server.py")
# Load only the sibling server under isolated Python (-I).
spec = importlib.util.spec_from_file_location("voice_server", SHARED)
shared = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(shared)
RATE = 24000
SAMPLES = 1920  # One 12.5 Hz CustomVoice codec frame.
CONTEXT = 25  # Same left context as Qwen's chunked_decode.


def load_cpu(folder):
    import torch
    from optimum.intel.openvino import OVModelForTextToSpeechSeq2Seq

    torch.set_num_threads(min(4, os.cpu_count() or 1))
    model = OVModelForTextToSpeechSeq2Seq.from_pretrained(
        str(folder), device="CPU", ov_config={"INFERENCE_NUM_THREADS": min(6, os.cpu_count() or 1)},
        local_files_only=True)
    # Optimum 2.4.1 patches Qwen's pipeline in place, so both backends
    # can use the same talker cancellation hook and speaker list.
    return generator(model._pipeline)


def capture_predictor(talker, predictor):
    import torch
    from types import SimpleNamespace
    buf = torch.zeros(1, 2, talker.config.hidden_size, device="cuda", dtype=torch.bfloat16)

    # Each 80 ms frame needs the same 15 dependent predictions. Capture
    # them together to avoid 15 calls through Transformers per audio frame.
    def run():
        tokens = []
        past = None
        for step in range(len(predictor.lm_head)):
            result = predictor(inputs_embeds=buf if not step else None,
                               input_ids=tokens[-1] if step else None,
                               generation_steps=step, past_key_values=past, use_cache=True)
            past = result.past_key_values
            values, ids = result.logits[:, -1].float().topk(50)
            # Exponential sampling keeps the draw on device during capture.
            probs = (values / 0.9).softmax(-1)
            index = (probs / torch.empty_like(probs).exponential_()).argmax(-1, keepdim=True)
            tokens.append(ids.gather(-1, index))
        return torch.cat(tokens, dim=1)

    with torch.no_grad():
        stream = torch.cuda.Stream()
        stream.wait_stream(torch.cuda.current_stream())
        with torch.cuda.stream(stream):
            for _ in range(3):
                run()
        torch.cuda.current_stream().wait_stream(stream)
        graph = torch.cuda.CUDAGraph()
        with torch.cuda.graph(graph):
            output = run()

    def predict(inputs_embeds):
        buf.copy_(inputs_embeds)
        graph.replay()
        return SimpleNamespace(sequences=output.to(inputs_embeds.device, copy=True))

    return predict


def install_predictor(original, predict):
    standard = original.generate

    def generate(inputs_embeds, **kwargs):
        # Only replay the exact sampling configuration captured above.
        if (inputs_embeds.shape[:2] == (1, 2) and kwargs.get("max_new_tokens") == 15
                and kwargs.get("do_sample") and kwargs.get("top_k") == 50
                and kwargs.get("top_p") == 1.0 and kwargs.get("temperature") == 0.9):
            try:
                return predict(inputs_embeds)
            except RuntimeError:
                # Retry just this frame without repeating any audio.
                original.generate = standard
        return standard(inputs_embeds=inputs_embeds, **kwargs)

    original.generate = generate


def load_cuda(folder):
    import torch
    from qwen_tts import Qwen3TTSModel

    if not torch.cuda.is_available():
        raise RuntimeError("CUDA unavailable")
    model = Qwen3TTSModel.from_pretrained(
        str(folder), device_map="cuda:0", dtype=torch.bfloat16, attn_implementation="sdpa")
    talker = model.model.talker
    try:
        install_predictor(talker.code_predictor, capture_predictor(talker, talker.code_predictor))
    except Exception:
        pass
    return generator(model)


def pcm(audio, rate):
    import numpy as np
    if rate != RATE or not len(audio) or not np.isfinite(audio).all():
        raise ValueError("Invalid audio")
    return (np.clip(audio, -1, 1) * 32767).astype("<i2").tobytes()


def generator(model):
    import torch
    speakers = set(model.get_supported_speakers())
    talker = model.model.talker
    tokenizer = model.model.speech_tokenizer

    def generate(job, stale, emit):
        codes = []
        sent = 0
        next_chunk = 5

        # qwen-tts 0.1.1 does not pass stopping_criteria through to the talker.
        def check_cancel(module, inputs):
            if stale():
                raise InterruptedError()

        def stream(module, inputs, output):
            nonlocal sent, next_chunk
            # Qwen 0.1.1 returns one complete set of codebooks per talker step.
            frame = output.hidden_states[-1]
            if frame is None:  # Prompt prefill
                return
            codes.append(frame)
            if len(codes) < next_chunk:
                return
            batch = torch.cat(codes[max(0, sent - CONTEXT):], dim=0)
            if (batch[:, 0] == talker.config.codec_eos_token_id).any():
                return
            audio, rate = tokenizer.decode([{"audio_codes": batch}])
            fresh = len(codes) - sent
            if len(audio[0]) != len(batch) * SAMPLES:
                raise ValueError("Unexpected Qwen frame length")
            emit(pcm(audio[0][-fresh * SAMPLES:], rate))
            next_chunk = 12 if not sent else len(codes) + 12
            sent = len(codes)

        language, default = {"en": ("English", "ryan"), "zh": ("Chinese", "vivian")}[job["language"]]
        voice = job.get("voice")
        if voice and voice not in speakers:
            return
        with talker.register_forward_pre_hook(check_cancel), talker.register_forward_hook(stream):
            audio, rate = model.generate_custom_voice(
                text=job["text"], language=language, speaker=voice or default,
                max_new_tokens=1024)
        # Qwen decodes the final waveform itself. Only send the unsent tail.
        if not sent or len(audio[0]) > sent * SAMPLES:
            emit(pcm(audio[0][sent * SAMPLES:], rate))

    return generate


def prefer(primary, backup):
    """Switch once per worker. A superseded line isn't a backend failure."""
    try:
        generate = primary()
    except Exception:
        return backup()
    fallback = None

    def speak(job, stale, emit):
        nonlocal generate, fallback
        played = False

        def forward(data):
            nonlocal played
            played = True
            emit(data)

        if generate is not None:
            try:
                return generate(job, stale, forward)
            except InterruptedError:
                raise
            except Exception:
                if stale():
                    raise InterruptedError() from None
                generate = None
                if played:  # Never repeat a prefix that has already played.
                    raise
        if stale():
            raise InterruptedError()
        if fallback is None:
            fallback = backup()
        return fallback(job, stale, emit)

    return speak


def load_shared(make):
    model = make()

    def generate(job, stale, emit):
        for sound in model.speak(job["text"], job["language"], job["voice"]):
            if stale():
                raise InterruptedError()
            emit(sound)

    return generate


def load():
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1",
                      OPENVINO_TELEMETRY_DISABLED="1")
    return load_installed(Path(sys.prefix).parent)


def load_installed(home):
    large = home / "model-1.7b"
    cpu = home / "openvino"

    def openvino():
        sys.path.insert(0, str(cpu / "lib"))
        return load_cpu(cpu / "model")

    # A separate installation leaves the previous model and CPU export intact.
    if all((large / name).is_file() for name in
           ("config.json", "model.safetensors", "speech_tokenizer/model.safetensors")):
        if (cpu / "model").is_dir():
            return prefer(lambda: load_cuda(large), openvino)
        return load_cuda(large)
    if (cpu / "model").is_dir():
        return prefer(openvino, lambda: load_cuda(home / "model"))
    return load_cuda(home / "model")


class PipeHub(shared.Hub):
    """Keep blocking Windows pipe reads and writes off the synthesis thread."""

    def __init__(self, door=None):
        super().__init__()
        self.door = door

    def run(self):
        while True:
            try:
                link = self.door.accept()
            except (AuthenticationError, EOFError, OSError):
                continue
            threading.Thread(target=self.connect, args=(link,), daemon=True).start()

    def connect(self, link):
        with link:
            self.exchange(iter(lambda: link.recv_bytes(65536), None), link.send_bytes)

    def exchange(self, lines, send):
        with self.change:
            window = self.join_window(None)  # The bridge sends jobs only after the ready frame.

        def write():
            try:
                while True:
                    with self.change:
                        self.change.wait_for(lambda: window.out or window not in self.windows)
                        if window not in self.windows:
                            return
                        data = window.out.popleft()
                    send(data)
            except OSError:
                return

        threading.Thread(target=write, daemon=True).start()
        try:
            for line in lines:
                with self.change:
                    self.submit(window, line)
        except (EOFError, OSError, ValueError, KeyError, TypeError):
            pass
        finally:
            with self.change:
                self.leave(window)
            if self.door is None:
                os._exit(0)

    def wake(self):
        with self.change:
            self.change.notify_all()

    def cleanup(self):
        pass


def watch(handle):
    # The model can hold the GIL inside a native library. Wait outside its process.
    import _winapi
    import queue
    deadlines = queue.SimpleQueue()

    def read():
        while True:
            data = sys.stdin.buffer.read(1)
            if not data:
                os._exit(0)
            deadlines.put(data[0])

    threading.Thread(target=read, daemon=True).start()
    timeout = None
    try:
        while True:
            timeout = deadlines.get(timeout=timeout) or None
    except queue.Empty:
        _winapi.TerminateProcess(handle, 1)
        os._exit(0)


def watchdog():
    if os.name != "nt":  # Standalone generator tests on Unix.
        import signal
        return signal.alarm
    import _winapi
    me = _winapi.GetCurrentProcess()
    handle = _winapi.DuplicateHandle(me, me, me, 1, True, 0)  # PROCESS_TERMINATE only.
    try:
        # Use the base interpreter directly so a venv launcher cannot drop the handle.
        monitor = subprocess.Popen(
            [sys._base_executable, "-I", __file__, "--watch", str(handle)],
            stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            startupinfo=subprocess.STARTUPINFO(lpAttributeList={"handle_list": [handle]}),
            creationflags=subprocess.CREATE_NO_WINDOW, bufsize=0)
    finally:
        _winapi.CloseHandle(handle)

    def alarm(seconds):
        monitor.stdin.write(bytes([seconds]))

    return alarm


def voice(factory):
    generate = factory()

    def speak(job, stale, emit):
        def chunk(audio):
            for start in range(0, len(audio), 16384):
                emit(audio[start:start + 16384])

        generate(job, stale, chunk)

    return RATE, speak


def serve(reader, writer, factory=load):
    def send(data):
        writer.write(data)
        writer.flush()

    hub = PipeHub()

    def start():
        # Native imports can wait for a Windows CRT lock held by a blocking stdin read.
        model = voice(factory)
        threading.Thread(target=hub.exchange, args=(reader, send), daemon=True).start()
        return model

    hub.speak(start, watchdog())


def endpoint(home, engine="qwen"):
    # Publish a complete, user-only key directory atomically even on simultaneous launches.
    folder = home / ".voice-pipe"
    if not folder.exists():
        scratch = Path(tempfile.mkdtemp(dir=home))
        try:
            (scratch / "key").write_bytes(os.urandom(32))
            try:
                scratch.rename(folder)
            except FileExistsError:
                pass
        finally:
            if scratch.exists():
                (scratch / "key").unlink(missing_ok=True)
                scratch.rmdir()
    key = (folder / "key").read_bytes()
    if len(key) != 32:
        raise ValueError("Invalid voice pipe key")
    words = SHARED.with_name("pronunciations.txt").read_bytes() if engine == "kokoro" else b""
    version = hashlib.sha256(key + SHARED.read_bytes() + Path(__file__).read_bytes() + words + sys.executable.encode()).hexdigest()
    return rf"\\.\pipe\peekpal-{engine}-" + version, key


def server(address, key, factory=load):
    # Bind before loading so simultaneous launches elect just one model owner.
    with Listener(address, family="AF_PIPE", authkey=key) as door:
        hub = PipeHub(door)
        hub.start()
        hub.speak(lambda: voice(factory), watchdog())


def bridge(address, key, reader, writer, engine="qwen"):
    try:
        link = Client(address, family="AF_PIPE", authkey=key)
    except FileNotFoundError:
        subprocess.Popen([sys.executable, "-I", __file__, "--server", engine],
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, creationflags=subprocess.CREATE_NO_WINDOW)
        for _ in range(100):
            time.sleep(0.05)
            try:
                link = Client(address, family="AF_PIPE", authkey=key)
                break
            except FileNotFoundError:
                continue
        else:
            raise TimeoutError("Voice server did not start")

    def forward():
        try:
            for line in reader:
                link.send_bytes(line)
        finally:
            os._exit(0)  # The window left. Release this connection even during synthesis.

    threading.Thread(target=forward, daemon=True).start()
    try:
        while True:
            writer.write(link.recv_bytes(16392))
            writer.flush()
    finally:
        os._exit(1)  # Server lost. The viewer retries with its current line.


if __name__ == "__main__":
    os.chdir(sys.prefix)
    if sys.argv[1:2] == ["--watch"]:
        watch(int(sys.argv[2]))
    else:
        import argparse
        args = argparse.ArgumentParser()
        args.add_argument("--server", action="store_true")
        args.add_argument("engine", nargs="?", choices=("qwen", "kokoro", "cosyvoice"), default="qwen")
        options = args.parse_args()
        factory = {"qwen": load, "kokoro": lambda: load_shared(shared.Kokoro),
                   "cosyvoice": lambda: load_shared(shared.CosyVoiceWu)}[options.engine]
        if options.server:
            server(*endpoint(Path(sys.prefix), options.engine), factory)
            sys.exit(0)
        with os.fdopen(os.dup(1), "wb") as output, open(os.devnull, "wb") as quiet:
            os.dup2(quiet.fileno(), 1)
            os.dup2(quiet.fileno(), 2)
            if sys.version_info < (3, 12, 4):
                serve(sys.stdin.buffer, output, factory)  # No user-only mkdir on older Python.
            else:
                bridge(*endpoint(Path(sys.prefix), options.engine), sys.stdin.buffer, output, options.engine)
