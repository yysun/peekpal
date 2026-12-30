"""One private stdin/stdout worker per Windows viewer. Same frames as voice_server.py.
A missing speaker ends the line without sound and leaves the current backend in use.
"""
import json
import os
from pathlib import Path
import struct
import sys
import threading

FAILED = 0xFFFFFFFF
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


def serve(reader, writer, factory=load):
    changed = threading.Condition()
    latest = None

    def read():
        nonlocal latest
        try:
            for line in reader:
                job = json.loads(line)
                with changed:
                    latest = job
                    changed.notify()
        finally:
            # Parent closed or crashed. Do not keep CUDA allocated during generation.
            os._exit(0)

    def frame(number, data=b""):
        writer.write(struct.pack("<II", number, FAILED if data is None else len(data)))
        if data:
            writer.write(data)
        writer.flush()

    # Windows CRT imports can wait for a lock held by a blocking stdin read.
    # No requests are sent until the ready frame.
    generate = factory()
    threading.Thread(target=read, daemon=True).start()
    frame(0, struct.pack("<I", RATE))
    previous = None
    while True:
        with changed:
            changed.wait_for(lambda: latest is not previous)
            previous = latest
        if not previous.get("text"):
            continue
        number = previous["id"]

        def emit(audio):
            for start in range(0, len(audio), 16384):
                if latest is not previous:
                    raise InterruptedError()
                frame(number, audio[start:start + 16384])

        try:
            generate(previous, lambda: latest is not previous, emit)
        except Exception:
            if latest is previous:
                frame(number, None)
            continue
        if latest is previous:
            frame(number)


if __name__ == "__main__":
    # Native dependencies may print banners. Only framed bytes may reach the viewer.
    os.chdir(sys.prefix)
    with os.fdopen(os.dup(1), "wb") as output, open(os.devnull, "wb") as quiet:
        os.dup2(quiet.fileno(), 1)
        os.dup2(quiet.fileno(), 2)
        serve(sys.stdin.buffer, output)
