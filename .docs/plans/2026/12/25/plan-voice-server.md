# Plan: a shared local voice server

For [these requirements](../../../../reqs/2026/12/25/req-voice-server.md). Story base: `ffeb779`. Work already in the tree at entry belongs to the story: the installed voice lists and a first draft of the server.

## Design

```mermaid
flowchart LR
  A[Window A<br/>served_voice.gd] -- private socket --> K[voice_server.py kokoro]
  B[Window B<br/>served_voice.gd] -- private socket --> K
  B -. if chosen .-> Q[voice_server.py qwen]
  A -- if chosen --> S[System voice]
```

- **One program, one process per voice in use.** `scripts/voice_server.py kokoro|qwen SOCKET`, run by that installation's Python. Only the chosen voice is loaded.
- **A Unix socket, not a port.** `/tmp/peekpal-<uid>/`, mode 700, since a socket path may have at most 103 bytes and home folders in tests are longer. Both sides check owner and mode, and refuse otherwise. The window checks once per use, not at each attempt. The name holds a hash of the installation and of every file of ours the server reads: its code and `pronunciations.txt`. So versions never mix.
- **The server never waits for a window.** One thread serves the sockets, without blocking and with a queue per window. The main thread loads and speaks. So a slow or stuck window holds up no other, and lines are read also while the voice loads or speaks.
- **A window never waits for the server.** It sends what fits and keeps only the newest unsent line. It reads until empty in each frame.
- **Messages.** One JSON line per headline in. Out: numbered frames of mono 16-bit sound, 48 KB/s, since socket buffers on macOS hold 8 KB and windows draw 30 frames a second. Only the newest line of a window counts. It drops what is still queued, but never cuts a frame. An empty one cancels.
- **Start and end.** A window connects, or starts the server and tries again. The server takes a lock and binds before it loads, so of two started at once one leaves, with its own exit code, which does not count as a failed start. It leaves 15 s after the last window left, also when that was during loading. If its socket file disappears, it gives up the lock and serves only the windows it has.
- **Sooner first sound.** Qwen streams. Kokoro cannot, so the server makes it clause by clause.
- **Playing.** `AudioStreamGenerator` with 0.7 s in hand. When it runs dry, it waits for 0.7 s again.
- **Failure.** An error in one line ends that line only, and is reported to its window. The server ends itself by alarm when loading takes 120 s or one piece of sound 60 s, also when stuck in native code. A window counts starts and failed lines, and forgets them when a line is complete. At three, or after 90 s without any new sound for a waiting line, the voice counts as missing until the window restarts, and the next available one reads. Playing time and a long headline do not count.

Rejected: a TCP port, which other users and web pages could reach; one process for both, which needs both libraries in one installation; a ready-made speech server, which opens a port and cannot drop a line halfway; one server per window through its standard input, which is simpler and enough for one window, but loads Qwen again for each further one, 2.4 GB each. The user asked for a shared one.

## Phased Tasks

### 1. The transport and the delay hold

- [x] Probe with the real voices before anything else is finished: a 15 s clause arrives whole while a second window is stuck, and the median first sound over the trial lines. If a delay target is missed, stop and report the numbers to the user, who decides on the target. Done on 25 December 2026: median 1.44 s (Kokoro) and 0.50 s (Qwen); a 13–19 s clause arrived whole beside a stuck window. Qwen had at least 0.56 s in hand throughout. Kokoro may pause up to 0.4 s after a short first clause.

### 2. The server keeps a voice loaded and shares it

- [x] `scripts/voice_server.py` with both engines. `scripts/speak.py` goes; its smoothing and voices move over.
- [x] `skill-tests/voice-server.test.mjs`: the real `serve()` with a stand-in engine. Two windows and one load; own headlines only; replace and cancel; the second start leaves; a stuck window beside a working one; an error in one line; a line sent while loading; end after the last window; a folder with the wrong mode is refused. `clauses()` on mixed text.

### 3. Windows read through it

- [x] `common/served_voice.gd`, used for both by `common/speech.gd`, which loses its Kokoro process handling.
- [x] `common/settings.gd`, `common/settings_screen.gd`: Qwen as a choice, with the note on memory.
- [x] `skill-tests/speech.test.mjs`: the old Kokoro scenarios (restore stays silent, no repeat, replace, pause, seek, mute, replay waits) through a stand-in server; the same player for Qwen; a voice that keeps failing after loading gives way; another `pronunciations.txt` gives another socket. The installed system voices, already written.

### 4. The documents say so

- [x] `docs/skill.md`: Qwen setup with pinned versions, the server, the page. `.docs/README.md`: a row for spoken headlines. One-line note in `req-settings.md`.

## Validation

`npm test`, and [the end-to-end scenarios](../../../../tests/test-voice-server.md) with the real voices on the user's Mac, at low volume and with isolated homes.

## Risks

- **`/tmp` is emptied while a server runs:** a new window starts a second one within about 5 s. Costs memory until the old one's windows close. Accepted.
- **Clause by clause changes Kokoro's intonation.** Heard only by the user. Reversible in one line.
- **Two windows ask at once:** one waits for the other's line to be made. Accepted, as both would sound over each other anyway.

No one-way changes: the stored settings gain one more value, which older versions read as the default.

## Milestones

- `3c9f23b`: the server, the windows and the documents. Focused tests passed.
- Fixes after the first code review: a window that leaves before it is let in, a pause before the first sound, and a server that dies halfway through a line.
- `5a1f7e5`, `a13183d`, `f4b201c`: those fixes, and no second reading of a complete line. Code review passed.
- `557dbf3`: main with iPhone sharing merged in.
- `56f6fc1`: checks for resuming halfway and for cancelling with the headline; the iPhone trial uses the new player.
