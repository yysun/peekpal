# Accurate agent status

## Summary

- A Claude turn stays open while a background helper works, and ends once, after the last one has reported and Claude has answered. The line says "working with a helper".
- "Waiting for you" shows while Claude waits for its question form, and after a turn that left a question open.
- A usage limit reads "hit its usage limit" instead of "stopped early".
- Relays announce the new words. Older relays and open pages keep the old ones.

[Requirements](../../../../reqs/2026/12/28/req-agent-status.md), [plan](../../../../plans/2026/12/28/plan-agent-status.md), [scenarios](../../../../tests/test-agent-status.md). Commits `f2b17cc`, `71275d2`, `5ccea8c`.

## Verification

The old and new readers over 40 real chats: turns that finished while a helper ran went from 167 to 0. No turn ended twice.

> **Final VR result** (`8fd8071..5ccea8c`). The reviewer read code and tests; the runs are the author's: npm test 61 passed and 1 skipped (Windows), viewer 80, relay 8, E2E 4.
>
> Acceptance criteria ("reader" is `tests/reader.test.mjs`):
>
> 1. Turn stays open, "working with a helper": complete. Reader, `status_test.gd`.
> 2. Helpers belong to the chat: complete. Reader, new message test.
> 3. Ends once, each helper counted once: complete. Reader, including a report just before the answer and a helper started during the wait. Whole-turn length is by code reading.
> 4. Failed and stopped helpers: complete. Reader.
> 5. Message, interruption or error ends the turn at once: complete. Reader.
> 6. "Waiting for you": complete. `status_test.gd`, `relay.test.mjs`.
> 7. Usage limit named, other errors not: complete. Reader, `status_test.gd`.
> 8. Views agree, older parts keep working: complete, partly by code reading. Relay and page combinations are tested in `parity.gd`, `relay.test.mjs` and `server.test.mjs`.
> 9. Nothing private leaves the reader: complete. Reader, `status_test.gd`.
> 10. Codex unchanged: complete. Existing Codex tests; `codex_log.gd` untouched.
>
> Plan tasks: all complete, including the "launch in mid-hold" test that was missing in round 1.
>
> Not run:
> - The phone reconnect send, and any real iPhone or older phone app.
> - The new wording in Voyage, Kart, Living Type and replay individually. They share the tested status code.
> - Windows.
> - The phone projection check after the last two commits, which do not touch its code.
>
> The round 2 finding about old numbers after a disconnect is fixed and tested.
>
> CR passed: no major findings
> VR passed: all acceptance criteria complete
> Risk: non-low (undocumented log format; reader, relay, page and phone compatibility).
> Round: CR 3 (delta only), VR 2.

## Notes

- Claude Code does not document how helpers report. If that changes, "working with a helper" would stay long after a chat is done.
- A background command does not hold a turn, as a development server never ends. A permission prompt looks like a running tool in the log.
- The web viewer shows the new words once its relay runs this version.
