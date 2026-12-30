"""One private stdin/stdout worker per Windows viewer. Same frames as voice_server.py."""
import json
import os
from pathlib import Path
import struct
import sys
import threading
from time import monotonic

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


def load_cuda(folder):
    import torch
    from qwen_tts import Qwen3TTSModel

    if not torch.cuda.is_available():
        raise RuntimeError("CUDA unavailable")
    model = Qwen3TTSModel.from_pretrained(
        str(folder), device_map="cuda:0", dtype=torch.bfloat16, attn_implementation="sdpa")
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
        started = None

        # qwen-tts 0.1.1 does not pass stopping_criteria through to the talker.
        def check_cancel(module, inputs):
            if stale():
                raise InterruptedError()

        def stream(module, inputs, output):
            nonlocal sent, next_chunk, started
            # Qwen 0.1.1 returns one complete set of codebooks per talker step.
            frame = output.hidden_states[-1]
            if frame is None:  # Prompt prefill
                return
            codes.append(frame)
            if len(codes) == 12:
                # Time seven steps after the first packet, excluding cold start.
                # Buffer enough audio to cover the expected synthesis deficit
                # plus one decoder window before crossing the player's 0.7 s.
                seconds = len(job["text"]) / (14 if job["language"] == "en" else 4)
                elapsed = max(0.001, monotonic() - started)
                speed = 7 * SAMPLES / RATE / elapsed
                lead = seconds * max(0, 1 - speed)
                # Allow half a second for decoding and pipe writes when behind.
                if speed < 1:
                    lead += 0.5
                # A brief slowdown should not defer the second packet to the end.
                lead = min(lead, seconds * 0.4)
                next_chunk = min(100, 12 + round(lead * RATE / SAMPLES))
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
            if not sent:
                started = monotonic()
                next_chunk = 12
            else:
                next_chunk = len(codes) + 12
            sent = len(codes)

        language, default = {"en": ("English", "ryan"), "zh": ("Chinese", "vivian")}[job["language"]]
        voice = job.get("voice")
        with talker.register_forward_pre_hook(check_cancel), talker.register_forward_hook(stream):
            audio, rate = model.generate_custom_voice(
                text=job["text"], language=language, speaker=voice if voice in speakers else default,
                max_new_tokens=1024)
        # Qwen decodes the final waveform itself. Only send the unsent tail.
        if not sent or len(audio[0]) > sent * SAMPLES:
            emit(pcm(audio[0][sent * SAMPLES:], rate))

    return generate


def prefer_cpu(cpu, cuda):
    """Switch once per worker. A superseded line isn't a backend failure."""
    try:
        generate = cpu()
    except Exception:
        return cuda()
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
            fallback = cuda()
        return fallback(job, stale, emit)

    return speak


def load():
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1",
                      OPENVINO_TELEMETRY_DISABLED="1")
    home = Path(sys.prefix).parent
    cpu = home / "openvino"
    if not (cpu / "model").is_dir():
        return load_cuda(home / "model")
    sys.path.insert(0, str(cpu / "lib"))
    return prefer_cpu(lambda: load_cpu(cpu / "model"), lambda: load_cuda(home / "model"))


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
