# Plane trails show status, labels show events

## Summary

Plane's wing trails hold the state of a turn on desktop, iPhone and the web: the plane's own color while it works, dashes while it waits for a helper, yellow for an open question, red for 5 seconds after a stop, none at idle. Event, combo and gold trails are gone. Every successful tool shows its name above the plane. The reader now shows when Codex waits for its helpers and counts each completed one.

[Requirements](../../../../reqs/2026/12/28/req-plane-status-events.md), [plan](../../../../plans/2026/12/28/plan-plane-status-events.md), [scenarios](../../../../tests/test-plane-status-events.md).

## Verification

`npm test` 62 passed, 1 skipped (Windows). Viewer 83, relay 8, E2E 4 passed on the final code. Over 114 real Codex chats: 73 waits shown, 252 of 252 completed helpers counted once, none left waiting. Every state rendered on desktop and in the hosted page.

### Final acceptance review

1. **One look per state: complete.** `status()` and `trail_color()` in Godot, `ribbon()` and `maneuver` on the web. `plane_status_test.gd` checks both agents, and `flight-mode` and `relay` tests cover the web. Your renders cover the look. Note: a desktop wing plane shrinks away as it leaves, at about 4.9 s by the code's timings, so its red ends with the plane. The lead keeps the full 5 s, fading in the last.
2. **Priority, interruption, new turn: complete.** The order is explicit in both implementations. Tests cover interruption without red and a new turn clearing red.
3. **No event, stunt, combo or gold color: complete.** The old color paths are gone. Tests cover events, combos and an idle stunt. Airshow and flight home are confirmed by code: `trail_color()` has no branch for either beyond the plane's tint. The white dive branch remains, and `phone_voice_test.gd` checks that a dive leaves a visible trail, though not its color.
4. **Tool labels: complete.** All seven words, the count and the failure case are tested in Godot. The web test covers "read" yielding to "go!", "command ×4", "helper" and failure.
5. **Event messages Off: complete.** `plane_status_test.gd` and `plane_questions_test.gd` check that labels and "?" disappear while the yellow plane stays. The web test covers "go!". Stunt names use the same guard in `tool()`, confirmed by code.
6. **Codex waits: complete.** `reader.test.mjs` covers launch mid-wait, two helpers, duplicates, waits that end without a helper, and replay. My log scan found 73 waits and 252 completions, all in their own turn; you report 252 of 252 counted once. Every view reads the same `activity.gd` line, and the relay schema already allows the wording.
7. **Page opening, reconnecting or returning: complete.** `relay.test.mjs` covers the plane the status line does not follow, no old moves or labels, and missed rows. You checked the hosted page by hand. This criterion was reworded after round 1: it now covers background tabs and states that they still play the last events, as before. I verified the current text. Tell the user about that wording, since it documents a limit rather than removing it.
8. **Privacy and compatibility: complete.** Waits carry an empty label, and the reader test finds no private text in the output. `web/relay/src`, `sites.gd` and `app/common/iphone` are unchanged.
9. **Guides: complete.** `docs/guide.md`, `docs/iphone.md` and `web/README.md` explain trails and labels. A search found no remaining gold, pink, violet or command-orange trail descriptions. The Chinese documents never described them.

**Plan tasks:** all nine are done and match the diff. The phone-reconnect task is tested through the Mac's stored helper state, not a second live phone connection. The generated page is rebuilt.

VR passed: all acceptance criteria complete

## Notes

- Not tried: a physical iPhone (not installed, as asked) and Windows. The web page's wiring was checked by hand only.
- The browser viewer shows this once the relay serves the new page.
- After the review the user limited the planes beside the main one to "command" and "helper", to keep the text down. Added with tests in all three viewers.
- Also after the review, at the user's request, the loop moved from the third successful command to the end of a turn that took a minute or more and left no question open. A plane beside the main one stays for it. The relay format gained page version 3 and status 2, so older pages and relays keep their feed without the loop. A separate review blocked the first version for breaking them, then passed the fix.
