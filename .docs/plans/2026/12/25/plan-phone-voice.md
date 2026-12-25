# Plan: voice on the iPhone, mute per device, choice of voices

Requirements: [req-phone-voice.md](../../../../reqs/2026/12/25/req-phone-voice.md) · Git base: `2310062`

```mermaid
flowchart LR
  S[voice server] -->|sound| P[served_voice.gd]
  P -->|plays, silent when its voice is muted| M[Mac speaker]
  P -->|same sound, as it arrives| Q[mac.gd queue]
  Q -->|binary frames, paired TLS| I[phone.gd player]
```

## Decisions

- **Voices.** `common/voices.gd` lists the ids and names. Settings keep one id for each engine and language: `kokoro_en`, `kokoro_zh`, `qwen_en`, `qwen_zh`. A line to the server gains `"voice"`. The server checks it against its own model: the speaker names in the metadata of Kokoro, the speakers of Qwen. Anything else reads with the default. The socket name follows the server code, so an old server is never asked.
- **One player for both devices.** The part of `served_voice.gd` that plays sound as it arrives moves to `common/streamed_sound.gd`: begin, add, end, play on, finish. The phone uses the same file.
- **The Mac's player always runs.** With its voice muted it plays at volume 0. So a line keeps its timing, replacing and replay rules in one place, and unmuting goes on in the middle.
- **To the phone.** `served_voice.gd` emits `opened(rate)`, `sounded(bytes)` and `ended`. `mac.gd` turns them into `voice.start {rate}`, binary frames of at most 16 KB and `voice.end`. The connection keeps the order, so frames need no number. Its socket buffer grows to 256 KB. Sound waits in its own queue and is handed over only while less than 32 KB wait in the socket, so there is always room for other messages.
- **Every stop reaches the phone.** `speech.cancel()` always emits `stopped`, also when the Mac has finished the line, because the phone runs behind. So do a reset, any source state but "watching", and a drop. Each empties the queue, and `voice.stop` follows while connected. The phone ignores sound without an open line.
- **Only what the phone shows.** `host.gd` says whether a line is live. A line goes to the phone only when it is live, is the text of the current snapshot, and the source is watching. A phone that connects halfway waits for the next headline.
- **Who listens.** A live line of Kokoro or Qwen: the Mac unless its voice is muted, or a connected phone that can play voice and whose voice is not muted. A replay, a sample or the system voice: the Mac only. With no listener no line is made, and a replay does not wait. That holds too when the voice of the Mac is muted halfway through a replayed line.
- **Old and new.** A new phone asks for `/voice2/audio1`. An old Mac sees the ending it knows and sends the sound controls. A new Mac sends voice only to that path. An old phone still gets `enabled: false`.
- **Limits on the phone.** A line over 8 MB, an odd size or an unknown rate ends the connection, as invalid messages do now. Sound counts for the 8 s check too. The unused receiver for complete clips goes: `valid_voice`, `MAX_CLIP`, `voice.playing`.
- **Mute.** Four settings: `muted` stays and now means the sound of the Mac. New and off by default are `phone_muted`, `voice_muted` and `phone_voice_muted`. An older version ignores and keeps them. `mac.gd` sends `phone_muted` as `muted`, and `voice` as 0 while the voice of the phone is muted, so no build of the phone needs to know more. A line that has begun goes on at volume 0, so unmuting lets the rest be heard.
- **Main.** At 0 it still mutes the sound of the Mac, and rising from 0 unmutes it. Any other move leaves the mute alone. It never changes the voice.
- **Samples.** With the voice of the Mac muted there is no sample, and the Voice page says why. While reading is off, the server is left again once the sample has ended.

Rejected: complete clips as in 37411fc, which wait for the whole line; speech made on the phone, which needs models or another voice there; a second player on the Mac, with its own timing.

## Risks

- Private speech crossing into another connection. Guarded by the queue being emptied in `drop()`, tested with a reconnect halfway.
- Both devices side by side are heard slightly apart. Accepted, one can be muted.
- Slow Wi-Fi: the phone waits for 0.7 s again when it runs dry, as the Mac does.
- One-way changes: none. Settings gain optional keys.

## Phased Tasks

### 1. Voices can be picked. One commit

- [x] `voices.gd`, `settings.gd`, `settings_screen.gd`, `speech.gd`, `served_voice.gd`, `voice_server.py`. Tests: a voice reaches the server, an unknown one reads with the default, samples, no server left after a sample while reading is off, each engine remembers its own. All listed ids exist in the installed models.

### 2. The iPhone reads. One commit

- [x] Probe first: sound from a Mac window to a phone window on this Mac over the real TLS connection, with time from the Mac's start to the phone's, and the size at which a send fails.
- [x] `streamed_sound.gd`, `mac.gd`, `link.gd`, `phone.gd`. A headless test over the real connection, started by `npm test` where possible: sound arrives equal, replaced and cancelled lines stop, a reconnect halfway brings nothing old, a stop after the Mac has finished, the source changing to waiting halfway, an old phone and an old Mac, bad frames, headlines while the queue is full and the phone reads slowly.

### 3. Each device has its own mute. One commit

- [x] `settings.gd`, `settings_screen.gd`, `speech.gd`, `host.gd`, `engine.gd`, `mac.gd`. Tests: each combination, a line halfway on each device, a replay with the Mac muted and the phone listening, Main moved while the Mac is muted, old settings files.

Milestones: `9f2e510` voices, `987a442` iPhone, `bd38e66` mutes, `39aac8d` "Play on" instead of "Mute", asked for by the user. `npm test` on `bd38e66`: 46 tests, 45 pass, 1 for Windows only. `8645bec` was merged into `main` at the user's request before CR had passed. The CR fixes follow on `main`.

### 4. Documents and the real phone

- [x] `docs/skill.md`, `docs/iphone.md`, superseded notes. Build and install the phone app with the user's approval, and let the user listen.
