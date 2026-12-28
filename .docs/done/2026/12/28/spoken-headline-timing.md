# Spoken headline timing

## Summary

Ollama keeps its model for 10 minutes and Qwen loads with the window, so speech starts sooner after a pause or a project switch. A headline now stays until this Mac has read it. Every headline shows. When several wait, the voice skips to the newest and to questions. An automatic project switch lets headlines finish first, for up to 30 s.

Requirements: [req-spoken-headline-timing.md](../../../../reqs/2026/12/28/req-spoken-headline-timing.md) · Plan: [plan-spoken-headline-timing.md](../../../../plans/2026/12/28/plan-spoken-headline-timing.md) · Scenarios: [test-spoken-headline-timing.md](../../../../tests/test-spoken-headline-timing.md)

## Verification

- `npm test`: 65 tests, 64 passed, 0 failed, 1 skipped. `npm run test:web`: viewer 84 and relay 8 passed. `npm run test:e2e`: 4 passed.
- Real Ollama and Qwen, headless, isolated home, one run each on an M5 Mac:

| From message to first sound | Old | New |
|---|---|---|
| First headline of a window | 7.86 s | 4.49 s |
| of which voice | 4.77 s | 1.20 s |
| Second headline | 3.79 s | 3.47 s |

- Three messages during a 6.3 s line: it played to its end, all four headlines showed in order, and only the newest of the three was read.

## Notes

- One run each is a check, not a distribution. Ollama was loaded in all of them, so the gain from 10 minutes was not timed. The 6 to 10 s requests in the Ollama log of that day are its evidence.
- An older PeekPal window that shares Ollama still asks for 1 minute, and the last request wins.
- An answer cut off at 300 letters does not count as a question.
- After 30 s a switch still drops what waits.
- Reviewed by its author, as low risk.

## Final VR result

All ten criteria complete. `tests/story.test.mjs`: 10 minutes. `tests/speech.test.mjs`: Qwen loads with the window, one server across a new window, none for Kokoro, system or voice off. `tests/spoken-delivery.test.mjs`: hold, order, questions, silent voice, voice off, remote listener, switch wait and its limit. `tests/headline_test.gd`: reading time in all four views.

VR passed: all acceptance criteria complete

VR risk: low — local delivery rules, nothing persisted, revertible
VR review round: 1; reviewer: not applicable
