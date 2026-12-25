"""Keep one voice loaded for all PeekPal windows of this user. No audio or chat files, and no network.

Usage: voice_server.py kokoro|qwen SOCKET, with the Python of that voice's installation. The first window starts it.
It leaves soon after the last window has left.

In: one JSON line per headline, {"id", "language", "voice", "text"}. An
unknown voice reads as the default one. A newer line, also one without text, replaces the
window's current one. Out: frames of two little-endian u32, the id and a byte count, then mono 16-bit sound. An empty
frame ends a headline, and the count FAILED gives it up. The frame of id 0 says that the voice is loaded, and holds the
sample rate as u32.
"""
import fcntl
import json
import os
import re
import select
import signal
import socket
import stat
import struct
import sys
import threading
import time
from collections import deque
from pathlib import Path

GRACE = 15  # Seconds to stay without a window, such as during a restart.
LOOK = 5  # Seconds between looks at the socket file.
SECOND = 3  # Exit code when another server has the lock.
FAILED = 0xFFFFFFFF  # Instead of a byte count: this line could not be read.


class Kokoro:
    rate = 24000

    def __init__(self):
        import sherpa_onnx as sherpa
        self.voices, self.speakers = {}, {}
        for language, folder in (("en", "english"), ("zh", "model")):
            model = Path(sys.prefix).parent / folder
            lexicons = [Path(__file__).with_name("pronunciations.txt"),
                        model / "lexicon-us-en.txt", model / "lexicon-zh.txt"]
            voice = sherpa.OfflineTtsKokoroModelConfig(
                model=str(model / "model.int8.onnx"), voices=str(model / "voices.bin"),
                tokens=str(model / "tokens.txt"), data_dir=str(model / "espeak-ng-data"),
                lexicon=",".join(map(str, lexicons)))
            self.speakers[language] = speakers(model / "model.int8.onnx")
            self.voices[language] = sherpa.OfflineTts(sherpa.OfflineTtsConfig(
                model=sherpa.OfflineTtsModelConfig(kokoro=voice, num_threads=4)))

    def speak(self, text, language, voice):
        import numpy as np
        # Speaker 3 is the default of both models, af_heart and zf_001.
        speaker = self.speakers[language].get(voice, 3)
        for part in clauses(text):  # The first is heard while the next is made.
            samples = np.asarray(self.voices[language].generate(part, sid=speaker, speed=1.0).samples, dtype="<f4").copy()
            edge = min(len(samples) // 2, round(self.rate * 0.015))  # Smooth both ends.
            if edge:
                ramp = np.linspace(0, 1, edge, dtype="<f4")
                samples[:edge] *= ramp
                samples[-edge:] *= ramp[::-1]
            yield (np.clip(samples, -1, 1) * 32767).astype("<i2").tobytes()


class Qwen:
    rate = 24000
    defaults = {"en": ("ryan", "english"), "zh": ("vivian", "chinese")}

    def __init__(self):
        import mlx.core as mx
        from mlx_audio.tts.utils import load_model
        mx.set_cache_limit(256 << 20)
        folder = Path(sys.prefix).parent / "model"
        self.model = load_model(folder)
        self.speakers = json.loads((folder / "config.json").read_text())["talker_config"]["spk_id"]
        for _ in self.speak("Ready.", "en", ""):  # The first line is slow. Do not let it be a headline.
            pass

    def speak(self, text, language, voice):
        import numpy as np
        default, name = self.defaults[language]
        for part in self.model.generate_custom_voice(text=text, speaker=voice if voice in self.speakers else default, language=name, stream=True,
                                                     streaming_interval=0.4):
            yield (np.clip(np.asarray(part.audio).reshape(-1), -1, 1) * 32767).astype("<i2").tobytes()


def speakers(model):
    """The voices of a Kokoro model by name. They stand in the metadata at the end of its file."""
    with open(model, "rb") as file:
        file.seek(-65536, os.SEEK_END)
        end = file.read()
    at = end.find(b"speaker2id")
    return {name.decode(): int(number) for name, number in re.findall(rb"(\w+)->(\d+)", end[at:])} if at >= 0 else {}


def clauses(text):
    """Split at punctuation, but keep very short parts with the next one."""
    parts, start = [], ""
    for part in re.split(r"(?<=[,;:.!?])\s+|(?<=[，。；：！？])", text):
        start = f"{start} {part}".strip() if start.isascii() else start + part
        if len(start) + 2 * len(re.findall(r"[\u3400-\u9fff]", start)) >= 14:
            parts.append(start)
            start = ""
    return parts + [start] if start.strip() else parts


class Window:
    def __init__(self, link):
        self.link, self.rest, self.job = link, b"", None
        self.out, self.cut = deque(), False  # Frames to send. The first may be partly sent.


class Hub(threading.Thread):
    """Serves the windows without ever waiting for one of them. The main thread loads and speaks."""

    def __init__(self, path):
        super().__init__(daemon=True)
        self.path, self.windows, self.rate = Path(path), [], None
        self.change = threading.Condition()
        self.left = time.monotonic()  # When the last window left.
        try:
            self.path.parent.mkdir(mode=0o700)
        except FileExistsError:
            pass
        folder = os.lstat(self.path.parent)
        if not stat.S_ISDIR(folder.st_mode) or folder.st_uid != os.getuid() or folder.st_mode & 0o077:
            sys.exit("Another user could reach " + str(self.path.parent))
        self.lock = os.open(f"{path}.lock", os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
        try:
            fcntl.flock(self.lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            sys.exit(SECOND)
        self.path.unlink(missing_ok=True)
        self.door = socket.socket(socket.AF_UNIX)
        self.door.bind(str(self.path))
        self.file = os.lstat(self.path).st_ino
        self.door.listen(16)
        self.door.setblocking(False)
        self.bell, self.ring = os.pipe()
        os.set_blocking(self.bell, False)
        os.set_blocking(self.ring, False)

    def run(self):
        try:
            self.serve_windows()
        finally:
            os._exit(1)  # Without this thread the process would only keep the lock and the memory.

    def serve_windows(self):
        while True:
            with self.change:
                writing = [w.link for w in self.windows if w.out]
                reading = [w.link for w in self.windows] + [self.bell] + ([self.door] if self.door else [])
            ready, free, _ = select.select(reading, writing, [], LOOK)
            with self.change:
                if self.door and not self.owns():
                    self.close_door()  # Someone emptied the folder. A new server may take over there.
                for item in ready:
                    if item is self.bell:
                        os.read(self.bell, 4096)
                    elif item is self.door:
                        self.welcome()
                for window in list(self.windows):
                    if (window.link in ready and not self.read(window)) or (window.link in free and not self.write(window)):
                        self.windows.remove(window)
                        window.link.close()
                        self.left = time.monotonic()
                        self.change.notify()

    def owns(self):
        try:
            return os.lstat(self.path).st_ino == self.file
        except OSError:
            return False

    def close_door(self):
        if self.owns():
            self.path.unlink()
        self.door.close()
        self.door = None
        os.close(self.lock)

    def welcome(self):
        try:
            link = self.door.accept()[0]
        except OSError:
            return
        try:
            link.setblocking(False)
            link.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 1 << 18)
        except OSError:  # Already gone. macOS refuses the option then.
            link.close()
            return
        window = Window(link)
        self.windows.append(window)
        if self.rate:
            window.out.append(frame(0, struct.pack("<I", self.rate)))

    def read(self, window):
        try:
            data = window.link.recv(65536)
            *lines, window.rest = (window.rest + data).split(b"\n")
            if lines:
                job = json.loads(lines[-1])
                window.job = {"id": int(job["id"]) & 0xFFFFFFFF, "text": str(job["text"]), "language": "zh" if job["language"] == "zh" else "en", "voice": str(job.get("voice", ""))}
                while len(window.out) > window.cut:  # What waits belongs to the replaced line. Never cut a frame.
                    window.out.pop()
                if self.rate:  # May have been among them.
                    window.out.append(frame(0, struct.pack("<I", self.rate)))
                self.change.notify()
        except BlockingIOError:
            return True
        except (OSError, ValueError, KeyError, TypeError):
            return False
        return bool(data) and len(window.rest) < 65536

    def write(self, window):
        try:
            while window.out:
                sent = window.link.send(window.out[0])
                window.cut = sent < len(window.out[0])
                if window.cut:
                    window.out[0] = window.out[0][sent:]
                    return True
                window.out.popleft()
        except BlockingIOError:
            pass
        except OSError:
            return False
        return True

    def wake(self):
        try:
            os.write(self.ring, b".")
        except BlockingIOError:
            pass

    def loaded(self, rate):
        with self.change:
            self.rate = rate
            for window in self.windows:
                window.out.append(frame(0, struct.pack("<I", rate)))
        self.wake()

    def post(self, window, data):
        """False when the window has left or has a newer line."""
        with self.change:
            if window not in self.windows or window.job:
                return False
            window.out.append(data)
        self.wake()
        return True

    def next(self):
        """Wait for a line. Ends the process when no window has been here for a while."""
        with self.change:
            while True:
                for window in self.windows:
                    job, window.job = window.job, None
                    if job and job["text"]:
                        self.windows.remove(window)  # To the back of the queue.
                        self.windows.append(window)
                        return window, job
                rest = self.left + GRACE - time.monotonic()
                if not self.windows and rest <= 0:
                    signal.alarm(60)
                    if self.door and self.owns():
                        self.path.unlink()
                    os._exit(0)  # Holding the condition, so that no window gets in now.
                self.change.wait(None if self.windows else rest)


def frame(line, sound=b""):
    return struct.pack("<II", line, len(sound)) + sound


def serve(make, path):
    # Outlive the window that started this, and its terminal. Libraries may print, so drop that.
    try:
        os.setsid()
    except OSError:
        pass
    null = os.open(os.devnull, os.O_RDWR)
    for stream in range(3):
        os.dup2(null, stream)
    # A program that the window runs at the same moment leaves its pipe here. The window would wait for its end for as
    # long as this server stays, and show no sessions.
    for inherited in os.listdir("/dev/fd"):
        if int(inherited) > 2:
            try:
                os.close(int(inherited))
            except OSError:  # The listing itself, already closed.
                pass
    os.environ["HF_HUB_OFFLINE"] = "1"
    os.umask(0o077)
    hub = Hub(path)  # Before loading, so that other windows wait here.
    hub.start()
    # The system ends this process at an alarm, also when a library hangs. So no handler here.
    signal.alarm(120)
    voice = make()
    signal.alarm(0)
    hub.loaded(voice.rate)
    while True:
        window, job = hub.next()
        signal.alarm(60)
        try:
            for sound in voice.speak(job["text"], job["language"], job["voice"]):
                signal.alarm(60)
                if len(sound) and not hub.post(window, frame(job["id"], sound)):  # An empty one would end the line.
                    break
            else:
                hub.post(window, frame(job["id"]))
        except Exception:  # This line only. The others may be fine.
            hub.post(window, struct.pack("<II", job["id"], FAILED))
        signal.alarm(0)


if __name__ == "__main__":
    serve({"kokoro": Kokoro, "qwen": Qwen}[sys.argv[1]], sys.argv[2])
