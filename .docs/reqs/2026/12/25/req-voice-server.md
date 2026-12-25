# A shared local voice server

> The non-goal "A choice between Qwen's voices" is superseded by [req-phone-voice.md](req-phone-voice.md).

Spoken headlines should start sooner, and Qwen should be available as a voice the user installs, like Kokoro. Asked for on 25 December 2026: "go straight to the server route now", for Kokoro and Qwen, with our own server code.

## Problem

The user cares most about the delay between a headline and its voice.

| Voice | Today | What goes wrong |
|---|---|---|
| Kokoro | Python starts and loads the model for every headline | 2.2–6.7 s before the first sound on the user's Mac. About 1 s of it is loading, the rest is making the whole line before playing any of it. |
| Qwen | Not available | It needs 4–9 s to load, so it only works if it stays loaded. It uses about 2.4 GB, so two PeekPal windows must not load it twice. |

One user and one Mac. The times were measured there while other work was running.

## Outcome

A headline starts to sound within about a second or two with either voice. Several PeekPal windows share one loaded voice. Nobody manages a server: it comes with the first window that reads and goes after the last.

## Acceptance

### Voices

- [x] **Qwen** is a third choice next to **Kokoro** and **System**, available when it is installed in `~/.local/share/peekpal/qwen`, and greyed out otherwise. Nothing is downloaded or shipped.
- [x] A voice that is missing or stops working gives way to another available one. The user gets no error screen and the window goes on.
- [x] The Voice page says that Qwen uses several GB of memory while it reads.

### Delay

- [x] Once a voice is loaded, the first sound comes in a median of at most 1.5 s for Qwen and 2.5 s for Kokoro, over [the six trial lines](../../../../tests/test-voice-server.md), on the user's Mac under normal use.
- [x] A line that runs dry pauses once instead of stuttering.
- [x] A newer headline replaces the current one, also halfway. Muted speech, a seek and leaving a replay stop it.

### The server

- [x] One server per voice serves all PeekPal windows of the user. Two windows load the model once, and each hears only its own headlines.
- [x] The first window that reads starts it. It ends by itself within 30 s after the last window stops reading, closes or crashes.
- [x] It outlives the window that started it while another one still reads.
- [x] It opens no network port and makes no request. Only the same user can reach it. Headlines stay out of process arguments, logs and files.
- [x] A new PeekPal version never talks to a server of an older one.

### Kept

- [x] Pause, resume, volume while speaking, and waiting for a line in a replay work as before with Kokoro. The system voice reads as before, apart from the picked voice [below](#also-in-this-change): **Automatic** now takes the best installed one.
- [x] Without Kokoro and Qwen no server starts. Neither does one while reading is off.

## Constraints

- macOS only, like Kokoro. Qwen needs Apple silicon.
- Each engine runs with the Python of its own installation, as their libraries are separate. So the shared server is one program that runs once per voice in use, not one process for both.

## Non-goals

- Connecting to speech servers made by others, or an address setting.
- A choice between Qwen's voices.
- Kokoro skipping English words missing from its dictionary, such as "404". Known, told to the user, separate.
- Sound from two windows at the same moment stays possible, as before.

## Also in this change

The lists of installed system voices on the Voice page were finished and tested before this story and not yet committed. They touch the same files and are delivered with it.

- [x] With **System**, the user picks one of the installed English and Mandarin voices and hears a sample.

## Documents

Changes the rules of [Spoken headlines](../../../../../docs/skill.md#spoken-headlines) and [Settings](../../../../../docs/skill.md#settings). Supersedes one rule of [the settings requirements](req-settings.md): mute silences music and effects, not the voice, which came later.
