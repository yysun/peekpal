# Voice on the iPhone, mute per device, and a choice of voices

> The exclusion of a settings screen on the phone is superseded by [req-phone-settings.md](../26/req-phone-settings.md).

The paired iPhone shows headlines but cannot read them. One mute silences music and effects on both devices, and nothing mutes the voice on one of them, so nobody can choose which device sounds. Kokoro and Qwen each read with one fixed voice.

The user asked for all three on 25 December 2026, committed step by step. They first chose one mute per device for everything, and then decided: **sound and voice are muted separately**, each on the Mac and on the iPhone.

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

- [ ] Each page has a **Play on** row with a button per device, lit where it is heard. The Sound page mutes music and effects on the Mac and, once an iPhone is paired, on the iPhone. The Voice page does the same for the voice. The four mutes never change each other, and all are remembered. **M** mutes the sound of the Mac. **V** turns reading on and off for the project, as before.
- [ ] Muting the voice stops it at once on that device, and unmuting lets the rest of the line be heard. It goes on on the other device. Only the system voice cannot go on, so muting ends its line.
- [ ] When nobody can hear a line, none is made, and a replay does not wait. That is so with the voice muted on every connected device, and with the voice of the Mac muted for a replay or the system voice.
- [ ] Changing Main does not unmute a muted Mac, except when it rises from 0. It never changes the voice.
- [ ] The Voice page and, while reading is on, the footer show that the voice of the Mac is muted.

## Changed behaviour the user should know

The music and effects of the iPhone no longer follow the mute of the Mac. The mute of the Mac still does not stop it from reading aloud.

## Non-goals

- The iPhone's own system voice, a settings screen on the phone, sample-accurate sync between the devices, voices cloned or described by text.

## Documents

Supersedes the voice parts of [req-iphone-audio.md](req-iphone-audio.md). Changes `docs/skill.md` and `docs/iphone.md`.
