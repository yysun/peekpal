"""One private stdin/stdout worker per Windows viewer. Same frames as voice_server.py."""
import json
import os
from pathlib import Path
import struct
import sys
import threading

FAILED = 0xFFFFFFFF
RATE = 24000


def load():
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1")
    import torch
    from qwen_tts import Qwen3TTSModel

    folder = Path(sys.prefix).parent / "model"
    if not torch.cuda.is_available():
        raise RuntimeError("CUDA unavailable")
    model = Qwen3TTSModel.from_pretrained(
        str(folder), device_map="cuda:0", dtype=torch.bfloat16, attn_implementation="sdpa")
    speakers = set(model.get_supported_speakers())

    def generate(job, stale):
        import numpy as np
        # qwen-tts 0.1.1 does not pass stopping_criteria through to the talker.
        def check_cancel(module, inputs):
            if stale():
                raise InterruptedError()

        language, default = {"en": ("English", "ryan"), "zh": ("Chinese", "vivian")}[job["language"]]
        voice = job.get("voice")
        with model.model.talker.register_forward_pre_hook(check_cancel):
            audio, rate = model.generate_custom_voice(
                text=job["text"], language=language, speaker=voice if voice in speakers else default,
                max_new_tokens=1024)
        if rate != RATE or not len(audio[0]) or not np.isfinite(audio[0]).all():
            raise ValueError("Invalid audio")
        return (np.clip(audio[0], -1, 1) * 32767).astype("<i2").tobytes()

    return generate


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
        try:
            audio = generate(previous, lambda: latest is not previous)
        except Exception:
            if latest is previous:
                frame(number, None)
            continue
        for start in range(0, len(audio), 16384):
            if latest is not previous:
                break
            frame(number, audio[start:start + 16384])
        else:
            frame(number)


if __name__ == "__main__":
    # Native dependencies may print banners. Only framed bytes may reach the viewer.
    os.chdir(sys.prefix)
    with os.fdopen(os.dup(1), "wb") as output, open(os.devnull, "wb") as quiet:
        os.dup2(quiet.fileno(), 1)
        os.dup2(quiet.fileno(), 2)
        serve(sys.stdin.buffer, output)
