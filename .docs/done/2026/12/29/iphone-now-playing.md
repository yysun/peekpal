# Identify and stop PeekPal from iOS

## Summary

The Lock Screen and Control Center identify PeekPal and show its icon. Stop or Pause ends the current session. The app releases its media controls on exit.

## Verification

The owner confirmed the in-place upgrade, saved settings, media card and Stop behavior. The simulator exercised repeated sessions, delayed callbacks, interruption, removal of metadata and restoration of the audio mixing option.

VR risk: non-low — system controls and audio-session ownership.
VR review round: 4; reviewer: reused
VR incomplete: the owner confirmed card updates and Stop removal. Foreground mixing after a second session was verified in the simulator only.

## Notes

The owner accepted delivery with the available evidence. Background playback may pause other media. The current headline replaces the original fixed track subtitle.
