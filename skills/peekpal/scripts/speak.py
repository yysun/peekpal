"""Read one headline from PeekPal's private pipe. No audio or chat files."""
import sys
from pathlib import Path

import sherpa_onnx as sherpa
import numpy as np

# Speaker 3 is the selected Mandarin sample in v1.1-zh and af_heart in v1.0.
model = Path(sys.prefix).parent / {"zh": "model", "en": "english"}[sys.argv[1]]
lexicons = [Path(__file__).with_name("pronunciations.txt"),
            model / "lexicon-us-en.txt", model / "lexicon-zh.txt"]
voice = sherpa.OfflineTtsKokoroModelConfig(
    model=str(model / "model.int8.onnx"), voices=str(model / "voices.bin"),
    tokens=str(model / "tokens.txt"), data_dir=str(model / "espeak-ng-data"),
    lexicon=",".join(map(str, lexicons)))
tts = sherpa.OfflineTts(sherpa.OfflineTtsConfig(
    model=sherpa.OfflineTtsModelConfig(kokoro=voice, num_threads=4)))
text = sys.stdin.buffer.readline().decode("utf-8").strip()
if text:
    audio = tts.generate(text, sid=3, speed=1.0)
    if audio.samples:
        # Return mono PCM to Godot. Smooth both ends over 15 ms, even on short lines.
        samples = np.asarray(audio.samples, dtype=np.float32).copy()
        edge = min(len(samples) // 2, round(audio.sample_rate * 0.015))
        if edge:
            ramp = np.linspace(0, 1, edge, dtype=np.float32)
            samples[:edge] *= ramp
            samples[-edge:] *= ramp[::-1]
        sys.stdout.buffer.write(audio.sample_rate.to_bytes(4, "little"))
        sys.stdout.buffer.write((np.clip(samples, -1, 1) * 32767).astype("<i2").tobytes())
