# Hear Relay voice and control background playback

## Summary

The native phone player requests live headlines over the existing authorized Relay connection. Tap the sky to reveal the lock with sound waves beside the gear. It saves the On or Off choice across restarts.

## Verification

The owner confirmed voice streaming with Wi-Fi off and silent locking after restarting with Off saved. Paired Node and simulated Sites tests covered foreground speech, background audio, mute, access loss, legacy viewing and direct Wi-Fi recovery. The control update passed the 60 selected tests and the extended storage-failure touch test. Xcode installed it over the original app with version 1.0.0 and build 1.0.3 unchanged.

VR risk: non-low — automatic playback of private relay speech.
VR review round: 3; reviewer: reused
VR incomplete: the owner confirmed Relay speech with Wi-Fi off and silent restart with Off saved. Locked cellular speech was not separately reported. Background relay audio passed in fixtures.

## Notes

The owner accepted delivery with the available evidence. Relay audio uses data while listening. Muting Voice stops speech requests. The system card can still show private headlines while music plays. Self-hosted Node operators must update and restart the relay for native speech.
