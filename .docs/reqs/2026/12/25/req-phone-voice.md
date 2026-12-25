# Voice on the iPhone, mute per device, and a choice of voices

The paired iPhone shows headlines but cannot read them. One mute silences music and effects on both devices and never the voice, so nobody can choose which device sounds. Kokoro and Qwen each read with one fixed voice.

The user asked for all three on 25 December 2026, committed step by step, and decided: **muting a device silences everything on it**, voice, music and effects.

## Acceptance

### Voices

- [ ] With **Kokoro** or **Qwen**, the user picks a voice for English and one for Mandarin and hears a sample, as with **System**. Each engine remembers its own. The defaults stay what they are now. After a sample no server stays loaded while reading is off.
- [ ] An unknown voice from a file or a window never stops the server. The default reads.

### Voice on the iPhone

- [ ] While reading is on and the phone is connected and not muted, it reads each new live headline with Kokoro or Qwen, made once for both devices.
- [ ] It starts within 0.5 s after the Mac has enough sound to start, on the user's Wi-Fi.
- [ ] A newer headline, a cleared or filtered one, turning reading off, a reset and a disconnect stop it. Nothing of an old line follows on a new connection.
- [ ] Sound goes only over the paired, encrypted connection, only for a headline that the phone shows, and never to disk.
- [ ] Headlines, activity and the 8 s connection check are not held up by sound.
- [ ] Phone builds and Macs from before this change still work together with new ones, without the phone voice.
- [ ] The system voice stays on the Mac, and the settings say so. Replays stay on the Mac.

### Mute per device

- [ ] The Sound page has a mute for the Mac and, once an iPhone is paired, one for the iPhone. Each silences voice, music and effects on its device only. **M** mutes the Mac. Both are remembered.
- [ ] Muting stops a line at once on that device, and unmuting lets the rest of it be heard. It goes on on the other device.
- [ ] When nobody can hear a line, none is made, and a replay does not wait. That is so with every connected device muted, and with the Mac muted for a replay or the system voice.
- [ ] Changing Main does not unmute a muted Mac, except when it rises from 0.
- [ ] The Voice page and the footer show that the Mac is muted. The footer does so while reading is on.

## Changed behaviour the user should know

A Mac that is muted now also stops reading aloud. The iPhone is no longer muted by the Mac's mute.

## Non-goals

- The iPhone's own system voice, a settings screen on the phone, sample-accurate sync between the devices, voices cloned or described by text.

## Documents

Supersedes the voice parts of [req-iphone-audio.md](req-iphone-audio.md) and "The voice is not muted" in [req-voice-server.md](req-voice-server.md). Changes `docs/skill.md` and `docs/iphone.md`.
