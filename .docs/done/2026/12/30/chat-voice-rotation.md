# Rotate voices across live chats

## Summary

Live headlines use the chat’s voice without showing or reading a session number. English and Mandarin share one Qwen rotation. Kokoro and System rotate each language separately.

New chats get unused voices first. After that, each line moves its speaker to the back of the rotation. An idle chat keeps its voice until another chat takes it. Open questions and pending summaries keep a voice busy even after a turn ends.

## Verification

- On macOS with Godot 4.8, `npm test` selected 35 files. 138 tests passed, three Windows-only tests skipped and none failed.
- Headless tests covered both log sources, preference changes, complete voice cycles, a silent plane aging out after 15 minutes, consecutive repeats after wraparound, delayed summaries and two Mandarin chats over Relay.
- The rotation tests used simulated speech. Native Windows playback and a physical iPhone were not verified.

## Notes

Rotation history stays in memory and resets on project change or restart. Samples and replay leave the rotation alone. A missing explicit model speaker skips that line. The installed Mac models contained all listed speakers when checked.
