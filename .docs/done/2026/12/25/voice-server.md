# Shared local voice server

## Summary

Kokoro and Qwen now stay loaded in `scripts/voice_server.py`, which all PeekPal windows of a user share through a private Unix socket. `common/served_voice.gd` starts it, sends headlines and plays the sound as it arrives. Qwen is a new choice on the Voice page, and the installed system voices can be picked there. `scripts/speak.py`, one process per headline, is gone.

Requirements: [req-voice-server.md](../../../../reqs/2026/12/25/req-voice-server.md) · Plan: [plan-voice-server.md](../../../../plans/2026/12/25/plan-voice-server.md) · Scenarios: [test-voice-server.md](../../../../tests/test-voice-server.md)

## Verification

- `npm test` on `56f6fc1`: 44 tests, 43 passed, 0 failed, 1 for Windows only.
- Real voices in two PeekPal processes on an M5 Mac, 25 December 2026:

| | Kokoro | Qwen |
|---|---|---|
| Median first sound, three runs each | 1.27–2.13 s | 0.70–0.92 s |
| Slowest single line | 4.1 s, on a busy Mac | 1.96 s, on a busy Mac |
| Memory of the server | 0.8 GB | 2.1 GB |
| Gone after the last window was killed | 15.0–15.2 s | 15.0–15.3 s |

## Notes

- Kokoro is made clause by clause. After a short first clause it may pause once, for a moment.
- **Automatic** for the system voice now takes the best installed voice instead of the first listed.
- In one Kokoro run both test windows ended for an unknown reason, without a crash report. Two later runs did not show it.
- On a busy Mac, tests that compare the clock within 5 s failed at times (`reader.test.mjs`). They pass alone.
- Not run: the whole `experiments/iphone/trial.py`. It needs visible windows, and sharing viewers must be closed. Its two speech steps were run headless without a phone.
- Kokoro still skips English words missing from its dictionary, such as "404".

## Final VR result

VR round 2, commit `56f6fc1`

**Voices**
- Qwen is a third choice, greyed out without its installation, nothing shipped or downloaded: **complete**. `settings_screen.gd`, `served_voice.gd`. The greyed Qwen button is shown by code, not by a test.
- A missing or failing voice gives way, no error screen: **complete**. `speech.test.mjs`: missing Kokoro, dying Qwen, 90 s of silence.
- The page states Qwen's memory use: **complete**. Shown once Qwen is chosen; asserted in `speech.test.mjs`.

**Delay**
- Median first sound over the six lines: **complete**. Kokoro 1.28 s (limit 2.5 s), Qwen 0.92 s (limit 1.5 s).
- A dry line pauses once: **complete**. One Kokoro line of six ran dry, once; Qwen never.
- A newer headline replaces; mute, seek and leaving a replay stop it: **complete**. `speech.test.mjs`, `voice-server.test.mjs`, E2E 5.

**The server**
- One server per voice, one load, own headlines only: **complete**. `voice-server.test.mjs`, E2E 2. Two windows reading at the same time were tested with a stand-in voice only.
- Started by the first window, gone within 30 s: **complete**. E2E 4: 15.0–15.3 s after the last window was killed, socket removed. Switching reading off closes the same connection; not timed with real voices.
- Outlives its starter: **complete**. E2E 3.
- No port, no request, same user only, headlines kept private: **complete**. E2E 6 found no network socket; folder mode tested; the rest by code. Traffic was not captured.
- Versions never mix: **complete**. The socket name hashes the server code, `pronunciations.txt` and the installation; tested for `pronunciations.txt`.

**Kept**
- Pause, resume, volume and replay waiting as before; the system voice as before apart from Automatic: **complete**. `speech.test.mjs`, now with a line paused halfway and handed to the player to its end. The wording on Automatic was changed after VR round 1; the user is to be told.
- No server without the voices or while reading is off: **complete**. E2E 7 for off; by code for not installed.

**Also in this change**
- Picking an English or Mandarin system voice, with a sample: **complete**. Real run with both lists and both samples; `speech.test.mjs`.

**Limits of the evidence**
- The Kokoro E2E ran headless on the merged code, before `56f6fc1`. Qwen ran in visible windows before the merge, according to the author. The server and player files are unchanged since both runs.
- The iPhone "audio" and "interrupt" steps were run in part by the author, without a connected phone. The whole `trial.py` was not run.

VR passed: all acceptance criteria complete

Subject to the full suite passing on `56f6fc1`. If it fails, this verdict does not hold.

VR risk: non-low — concurrency, process lifecycle and local IPC across windows
VR review round: 2; reviewer: reused
