"""Keep one voice loaded for all PeekPal windows of this user. No audio or chat files, and no network.

Usage: voice_server.py kokoro|qwen|cosyvoice SOCKET, with the Python of that voice's installation. The first window starts it.
It leaves soon after the last window has left.

In: one JSON line per headline, {"id", "language", "voice", "text"}. Only an empty voice uses the default.
A missing speaker ends the line without sound. A newer line, also one without text, replaces the
window's current one. Out: frames of two little-endian u32, the id and a byte count, then mono 16-bit sound. An empty
frame ends a headline, and the count FAILED gives it up. The frame of id 0 says that the voice is loaded, and holds the
sample rate as u32. Clients asking for status also get header-only QUEUED and SYNTHESIZING frames.
"""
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
import unicodedata
from collections import deque
from pathlib import Path

GRACE = 15  # Seconds to stay without a window, such as during a restart.
LOOK = 5  # Seconds between looks at the socket file.
SECOND = 3  # Exit code when another server has the lock.
FAILED = 0xFFFFFFFF  # Instead of a byte count: this line could not be read.
QUEUED = FAILED - 1
SYNTHESIZING = FAILED - 2
LOAD_TIMEOUT = 120
SYNTHESIS_TIMEOUT = 60


class Kokoro:
    rate = 24000

    def __init__(self):
        import sherpa_onnx as sherpa
        self.voices, self.speakers, self.known = {}, {}, {}
        for language, folder in (("en", "english"), ("zh", "model")):
            model = Path(sys.prefix).parent / folder
            lexicons = [Path(__file__).with_name("pronunciations.txt"),
                        model / "lexicon-us-en.txt", model / "lexicon-zh.txt"]
            voice = sherpa.OfflineTtsKokoroModelConfig(
                model=str(model / "model.int8.onnx"), voices=str(model / "voices.bin"),
                tokens=str(model / "tokens.txt"), data_dir=str(model / "espeak-ng-data"),
                lexicon=",".join(map(str, lexicons)))
            for file in lexicons[:2]:
                for row in file.read_text("utf-8").splitlines():
                    word, _, sounds = row.partition(" ")
                    self.known.setdefault(word, sounds.replace(" ", ""))
            self.speakers[language] = speakers(model / "model.int8.onnx")
            self.voices[language] = sherpa.OfflineTts(sherpa.OfflineTtsConfig(
                model=sherpa.OfflineTtsModelConfig(kokoro=voice, num_threads=4)))

    def speak(self, text, language, voice):
        import numpy as np
        import sherpa_onnx as sherpa
        # Speaker 3 is the default of both models, af_heart and zf_001.
        speaker = self.speakers[language].get(voice) if voice else 3
        if speaker is None:
            return
        for part in clauses(text):  # The first is heard while the next is made.
            how = sherpa.GenerationConfig()
            how.sid, how.speed = speaker, 1.0
            if language == "en":  # From text, sherpa leaves out every word that its lexicon lacks.
                sounds = english(part, self.known)
                if not sounds.strip(" ,;:.!?—"):
                    continue
                how.phoneme_codepoints = [[ord(sound) for sound in sounds]]
            samples = np.asarray(self.voices[language].generate(mandarin(part, self.known), how).samples, dtype="<f4").copy()
            edge = min(len(samples) // 2, round(self.rate * 0.015))  # Smooth both ends.
            if edge:
                ramp = np.linspace(0, 1, edge, dtype="<f4")
                samples[:edge] *= ramp
                samples[-edge:] *= ramp[::-1]
            yield (np.clip(samples, -1, 1) * 32767).astype("<i2").tobytes()


class CosyVoiceWu:
    rate = 24000
    shanghai = "最少辰光阿拉是做撒呃喃，有钞票就是到银行里保本保息。"
    mandarin = "希望你以后能够做的比我还好呦。"

    def __init__(self):
        import logging
        # Upstream logs the input at INFO. Never let chat text enter its logs.
        logging.disable(logging.CRITICAL)
        os.environ.update(HF_HUB_OFFLINE="1", MODELSCOPE_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1")
        runtime = Path(sys.prefix).parent
        home = runtime.parent / "cosyvoice2-wu"
        source = runtime / "src"
        sys.path[:0] = [str(source), str(source / "third_party/Matcha-TTS")]
        import torch
        from cosyvoice.cli.cosyvoice import CosyVoice2
        torch.set_num_threads(min(6, os.cpu_count() or 1))
        self.model = CosyVoice2(str(home / "model"), fp16=torch.cuda.is_available())
        self.wu_reference = str(home / "src/figs/A0002_S0003_0_G0003_G0004_33.wav")
        self.reference = str(source / "asset/zero_shot_prompt.wav")
        self.cached = set()
        if self.model.sample_rate != self.rate:
            raise ValueError("Expected 24 kHz CosyVoice2-Wu-SFT")

    def speak(self, text, language, voice):
        voice = voice or ("english" if language == "en" else "shanghai")
        if voice not in (("english",) if language == "en" else ("shanghai", "mandarin")):
            return
        import numpy as np
        # Wu-SFT uses the reference recording and its transcript. A dialect tag is read aloud.
        wu = voice == "shanghai"
        reference = self.wu_reference if wu else self.reference
        transcript = self.shanghai if wu else self.mandarin
        speaker = "shanghai" if wu else "mandarin"
        if speaker not in self.cached:
            self.model.add_zero_shot_spk(transcript, reference, speaker)
            self.cached.add(speaker)
        text = text.replace("<|", "").replace("|>", "").strip()
        if not text:
            return
        # A second synthesis at a comma can cost more than the playback buffer saves.
        short = wu and len(text) <= 18
        for part in ([text] if short else clauses(text)):
            options = dict(zero_shot_spk_id=speaker, stream=not short, text_frontend=False)
            if language == "en":
                chunks = self.model.inference_cross_lingual(part, reference, **options)
            else:
                chunks = self.model.inference_zero_shot(part, transcript, reference, **options)
            try:
                for chunk in chunks:
                    samples = chunk["tts_speech"].flatten().cpu().numpy()
                    yield (np.clip(samples, -1, 1) * 32767).astype("<i2").tobytes()
            finally:
                # The model releases its per-line thread and buffers only on exhaustion.
                deque(chunks, maxlen=0)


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
        if voice and voice not in self.speakers:
            return
        for part in self.model.generate_custom_voice(text=text, speaker=voice or default, language=name, stream=True,
                                                     streaming_interval=0.4, max_tokens=round(longest(text) * 12.5)):
            yield (np.clip(np.asarray(part.audio).reshape(-1), -1, 1) * 32767).astype("<i2").tobytes()


def longest(text):
    """Seconds a line may take. Qwen sometimes misses its end and would go on for minutes. Usual takes stay well below."""
    han, digits = len(re.findall(r"[\u3400-\u9fff]", text)), len(re.findall(r"\d", text))
    return 3 + 0.12 * (len(text) + 2 * han + 4 * digits)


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


ONES = """zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen
eighteen nineteen""".split()
TENS = "twenty thirty forty fifty sixty seventy eighty ninety".split()
ORDINALS = {"one": "first", "two": "second", "three": "third", "five": "fifth", "eight": "eighth", "nine": "ninth", "twelve": "twelfth"}
SIGNS = {"%": " percent ", "°": " degrees ", "&": " and ", "+": " plus ", "=": " equals ", "×": " times "}
NUMBER = r"\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:\.\d+)*"


def count(n):
    """A whole number in English words."""
    if n < 20:
        return ONES[n]
    if n < 100:
        return TENS[n // 10 - 2] + (" " + ONES[n % 10] if n % 10 else "")
    for size, name in ((10 ** 9, "billion"), (10 ** 6, "million"), (1000, "thousand"), (100, "hundred")):
        if n >= size:
            return f"{count(n // size)} {name}" + (" " + count(n % size) if n % size else "")


def count_mandarin(n):
    if n < 10:
        return "零一二三四五六七八九"[n]
    if n < 20:
        return "十" + (count_mandarin(n % 10) if n % 10 else "")
    for size, name in ((10 ** 8, "亿"), (10 ** 4, "万"), (1000, "千"), (100, "百"), (10, "十")):
        if n >= size:
            rest = n % size
            gap = "零" if rest and rest < size // 10 else ""
            if 10 <= rest < 20:  # 一百一十, not 一百十.
                return count_mandarin(n // size) + name + gap + "一" + count_mandarin(rest)
            return count_mandarin(n // size) + name + gap + (count_mandarin(rest) if rest else "")


def number(text, whole, point, join):
    """2,048 and 0.35 and 1.2.3. Long numbers and those with a leading zero are read digit by digit."""
    first, *rest = text.replace(",", "").split(".")
    digits = lambda part: join.join(whole(int(one)) for one in part)
    say = lambda part: digits(part) if len(part) > 12 or (len(part) > 1 and part[0] == "0") else whole(int(part))
    return (join + point + join).join([say(first)] + ([digits(rest[0])] if len(rest) == 1 else [say(part) for part in rest]))


def ordinal(match):
    *before, last = count(int(match[1])).split() if len(match[1]) < 13 else [match[1]]
    return " ".join(before + [ORDINALS.get(last) or (last[:-1] + "ieth" if last.endswith("y") else last + "th")])


def sounds_of(word, known):
    """The sounds of a word. The lexicon has few regular forms, such as labels or restored, so make them from the word."""
    if word in known:
        return known[word]
    for end, stems in (("'s", [word[:-2]]), ("s", [word[:-1], word[:-2] if word.endswith("es") else "", word[:-3] + "y" if word.endswith("ies") else ""]),
                       ("ed", [word[:-1], word[:-2], word[:-3] + "y" if word.endswith("ied") else "", word[:-3] if word[-3:-2] == word[-4:-3] else ""]),
                       ("ing", [word[:-3], word[:-3] + "e", word[:-4] if word[-4:-3] == word[-5:-4] else ""])):
        if not word.endswith(end) or word.endswith("ss"):
            continue
        for stem in stems:
            sounds = known.get(stem) or compound(stem, known) if len(stem) > 2 else None
            if not sounds:
                continue
            last = sounds[-1]
            if end == "ing":
                return sounds + "ɪŋ"
            if end == "ed":
                return sounds + ("ᵻd" if last in "td" else "t" if last in "pkfθʃsʧ" else "d")
            return sounds + ("ᵻz" if last in "szʃʒʧʤ" else "s" if last in "ptkfθ" else "z")
    return compound(word, known)


def compound(word, known):
    """Two known words in one, such as worktree."""
    for at in range(3, len(word) - 2):
        if word[:at] in known and word[at:] in known:
            return known[word[:at]] + known[word[at:]].replace("ˈ", "ˌ")
    return None


def pieces(word, known):
    """A word as the parts that can be read: itself, the parts of a name such as GitHub, or its letters."""
    if sounds_of(word.lower(), known):
        return [word.lower()]
    parts = re.findall(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+(?:'[a-z]+)?", word)
    if len(parts) > 1:
        return [piece for part in parts for piece in (list(part.lower()) if part.isupper() and len(part) < 4 else pieces(part, known))]
    return [letter for letter in word.lower() if letter != "'"]


def plain(text):
    return unicodedata.normalize("NFKC", text.replace("’", "'"))


def english(text, known):
    """Text as the sounds of its words, with its punctuation."""
    text = re.sub(r"\$(" + NUMBER + ")", r"\1 dollars", plain(text))
    text = re.sub(r"(?<![\w.])[-−](?=\d)", " minus ", text)
    text = re.sub(r"\b(\d+)(?:st|nd|rd|th)\b", ordinal, text)
    text = re.sub(NUMBER, lambda match: f" {number(match[0], count, 'point', ' ')} ", text)
    text = re.sub("[" + "".join(SIGNS) + "]", lambda match: SIGNS[match[0]], text)
    text = "".join(one for one in unicodedata.normalize("NFD", text) if not unicodedata.combining(one))
    spoken = ""
    for word, mark in re.findall(r"([A-Za-z]+(?:'[A-Za-z]+)*)|([,;:.!?—…])(?=\s|$)", text):
        if mark:
            spoken += mark
        else:
            for piece in pieces(word, known):
                spoken += (" " if spoken and spoken[-1].isalpha() else "") + sounds_of(piece, known)
    return spoken


def mandarin(text, known):
    """Text that the voice can read whole: numbers in Chinese, and other words in parts that the lexicon has."""
    def word(match):
        parts = []
        for piece in pieces(match[0], known):
            # Only words of the lexicon can be read here. The plain word is closer than nothing.
            near = [piece] + [piece[:-cut] + end for cut in (1, 2, 3) for end in ("", "e", "y")]
            halves = [[piece[:at], piece[at:]] for at in range(3, len(piece) - 2)]
            parts += next(([one] for one in near if one in known), None) or next((two for two in halves if all(one in known for one in two)), list(piece))
        return " ".join(parts)
    if not re.search(r"[\u3400-\u9fff]", text):
        return text
    text = re.sub(f"({NUMBER})%", r"百分之\1", text.replace("’", "'"))
    text = re.sub(r"(?<![\d.])2(?=\s*[个条次项处种名张份位])", "两", text)
    text = re.sub(NUMBER, lambda match: number(match[0], count_mandarin, "点", ""), text)
    return re.sub(r"[A-Za-z]+(?:'[A-Za-z]+)*", word, text)


class Window:
    def __init__(self, link):
        self.link, self.rest, self.job = link, b"", None
        self.out, self.cut = deque(), False  # Frames to send. The first may be partly sent.


class Hub(threading.Thread):
    """One model, one replaceable line per window, and round-robin scheduling."""

    def __init__(self):
        super().__init__(daemon=True)
        self.windows, self.rate = [], None
        self.change = threading.Condition()
        self.left = time.monotonic()

    def join_window(self, link):
        window = Window(link)
        self.windows.append(window)
        if self.rate:
            window.out.append(frame(0, struct.pack("<I", self.rate)))
        return window

    def leave(self, window):
        self.windows.remove(window)
        self.left = time.monotonic()
        self.change.notify_all()

    def submit(self, window, line):
        job = json.loads(line)
        window.job = {"id": int(job["id"]) & 0xFFFFFFFF, "text": str(job["text"]), "language": "zh" if job["language"] == "zh" else "en", "voice": str(job.get("voice", ""))}
        while len(window.out) > window.cut:  # What waits belongs to the replaced line. Never cut a frame.
            window.out.pop()
        if self.rate and window.link is not None:  # May have been among them.
            window.out.append(frame(0, struct.pack("<I", self.rate)))
        if job.get("status") is True and window.job["text"]:
            window.job["status"] = True
            window.out.append(struct.pack("<II", window.job["id"], QUEUED))
            self.wake()
        self.change.notify_all()

    def stale(self, window):
        with self.change:
            return window not in self.windows or window.job is not None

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
                        if job.get("status"):
                            self.post(window, struct.pack("<II", job["id"], SYNTHESIZING))
                        return window, job
                rest = self.left + GRACE - time.monotonic()
                if not self.windows and rest <= 0:
                    self.cleanup()
                    os._exit(0)  # Holding the condition, so that no window gets in now.
                self.change.wait(None if self.windows else rest)

    def speak(self, factory, alarm):
        alarm(LOAD_TIMEOUT)
        rate, generate = factory()
        alarm(0)
        self.loaded(rate)
        while True:
            window, job = self.next()

            def emit(audio):
                alarm(SYNTHESIS_TIMEOUT)
                if len(audio) and not self.post(window, frame(job["id"], audio)):
                    raise InterruptedError()

            alarm(SYNTHESIS_TIMEOUT)
            try:
                generate(job, lambda: self.stale(window), emit)
                self.post(window, frame(job["id"]))
            except Exception:
                self.post(window, struct.pack("<II", job["id"], FAILED))
            finally:
                alarm(0)


class SocketHub(Hub):
    def __init__(self, path):
        import fcntl
        super().__init__()
        self.path = Path(path)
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
                        self.leave(window)
                        window.link.close()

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
        self.join_window(link)

    def read(self, window):
        try:
            data = window.link.recv(65536)
            *lines, window.rest = (window.rest + data).split(b"\n")
            if lines:
                self.submit(window, lines[-1])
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

    def cleanup(self):
        signal.alarm(60)
        if self.door and self.owns():
            self.path.unlink()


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
    hub = SocketHub(path)  # Before loading, so that other windows wait here.
    hub.start()

    def factory():
        voice = make()

        def generate(job, stale, emit):
            for sound in voice.speak(job["text"], job["language"], job["voice"]):
                emit(sound)

        return voice.rate, generate

    hub.speak(factory, signal.alarm)


if __name__ == "__main__":
    serve({"kokoro": Kokoro, "qwen": Qwen, "cosyvoice": CosyVoiceWu}[sys.argv[1]], sys.argv[2])
