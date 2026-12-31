# Message Echo

## Summary

**Your messages** now separates the original preview (On), a local acknowledgment (Echo) and silence (Off). Existing Cue settings resolve to Off so an upgrade cannot reveal hidden words. Plane and Voyage use the gold headline space and keep the area above the vehicle clear.

Echo asks for a second-person restatement that preserves questions and constraints. PeekPal randomly picks an English or Chinese opener. A greeting can repeat twice before it has to change.

## Verification

`npm test` selected 37 files on macOS. 143 tests passed, three skipped and none failed. Codex and Claude Code fixtures covered silent previews, private acknowledgments and interruption. Seeded English and Chinese runs allowed doubles and excluded triples. Settings tests covered legacy Cue and all three modes.

Selected Echo in the running macOS Plane viewer and confirmed that the preference persisted with desktop voice enabled.

## Notes

This follow-up replaces the On and Cue behavior in [request readback](request-readback.md). Echo requires a local model and never falls back to displaying the original. Kart retains “go!” only with On. The [guide](../../../../../docs/guide.md#your-messages-on-screen) describes the three choices and sharing behavior.

The automated checks use a loopback model and a voice spy. Live model phrasing and audible playback were not evaluated in this check.
