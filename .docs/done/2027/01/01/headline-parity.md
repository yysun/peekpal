# Spoken headlines after large opening messages

## Summary

Automatic switching missed a Claude Code chat whose first working directory appeared in an image-bearing row that extended beyond the 256 KiB probe. The viewer now reads through a bounded opening record and checks its origin. Both agents get room for a large prompt with adjacent turn records. Claude text blocks use the same per-block identity for story generation and direct updates. The shared delivery queue is unchanged.

## Verification

VR risk: non-low — project selection affects private message visibility and speech.
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete

All four criteria and plan tasks are supported by the recorded evidence. The selected suite passed 68/68. Recorded chats verified discovery, and isolated fixtures verified 16/16 playback starts with installed engines. Physical speaker output and historical playback remain unverified.

See the [test record](../../../../tests/test-headline-parity.md) for actual opening and prompt counts and the bounded scan tradeoff.

- AR risk: non-low — automatic project selection. AR review round: 3; reviewer: reused. AR passed: no blocking architecture flaws.
- SA risk: non-low — visibility across projects. SA review round: 2; reviewer: reused. SA passed: no blocking scenario gaps.
- CR risk: non-low — private chat boundaries. CR review round: 2; reviewer: reused. CR fixed: Malformed opening records now stop discovery, while incomplete writes remain retryable. The regression test covers both cases; rerun result passed.

## Notes

Only the selected project supplies spoken headlines. Plan introductions still stay out when the reply already has text. Private thinking, sidechains and ordinary tool inputs remain excluded. No playback tuning or change to saved settings. Local branch only.
