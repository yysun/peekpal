# Phase 4 · iPhone audio

## Summary

The paired iPhone follows the Mac Sound page and plays local music, wind and engine sounds. Exported builds load the imported tracks. iOS Playback with mixing keeps audio audible in Silent Mode. Both devices can play together.

## Verification

VR passed: all revised acceptance criteria complete at `f21da5f`. The user confirmed music and engine sound on the signed iPhone. Isolated mixer checks verified both channels, mute and restore. The phone sustained 29.90 FPS and resumed with a 64 ms draw acknowledgement. Narration remains Mac-only pending the user’s server. TT passed 38 with one Windows skip after a replay timeout passed on rerun. ET passed 4/4, and the pairing and audio trial passed.

## Notes

The Mac retains local speech controls from e098ed0. The earlier sender experiment at 37411fc was removed in f21da5f. Read headlines is off. The phone receives an explicit disabled voice flag. No voice server integration was attempted. The real device was unmuted through PeekPal Sound at its existing 40% level. System volume was untouched. See the [guide](../../../../../docs/iphone.md#listen-on-the-phone).
