# Plan: Plane trails show status, labels show events

Requirements: [req-plane-status-events.md](../../../../reqs/2026/12/28/req-plane-status-events.md). Git base: `eb65619e679d1a868bc19ceb09ff331818d9a961`.

## Decisions

- **State is derived, never stored.** Godot reads the turn's running tools and open questions, which already make the status line. The web viewer derives the same from the cues it already gets. When a page opens or reconnects, it reads the running tools from the 32 rows in the snapshot (`flight.recent`), without playing them. A turn with no row there falls back to the activity line. The relay schema stays as it is.
- **Codex helper wait** = a `wait_agent` call until its `CollabAgentToolCall` or call output. In 300 recent logs all 73 waits had a turn id, their end reused the call id, and no token row came between. The first `SubAgentActivity` "completed" during a wait finishes the wait's own tool, any other finishes under its own id. So a helper counts once, and a wait that times out counts as none.
- A wait that ends without a completed helper sends no event. The next reply clears it, as for any tool without a result. The reader forgets it at once.
- The wait goes through `record()`, so waits from before the launch are not played and replay has them.
- **An open question keeps its plane whatever Event messages says.** The setting now gates only the "?". The camera stays with that plane too.
- **Dashes, not a pulse.** The trail is a path in space, so a pulse of the color at the wing becomes dashes.
- **Labels reuse the "edit" label** and its count. The words are `Activity.PAST`.

No one-way change. Undo is a revert.

## Phased Tasks

### 1. Codex helpers in the reader

- [x] `app/common/codex_log.gd`: start on `wait_agent`, finish on a completed helper, forget at the end of the wait. `tool()` does not erase `running`, so do that here.
- [x] `tests/reader.test.mjs`: one wait with two helpers, a completion outside a wait, a timed-out wait, a launch during a wait, replay, no private text. `tests/status_test.gd`: a phone that reconnects during a Codex wait.

### 2. Status trail and event labels in Godot (desktop and iPhone)

- [x] `app/plane/plane.gd`, `app/plane/main.gd`: trail from status; drop event, combo and gold colors. `crew()` keeps the plane of an open question; `tests/plane_questions_test.gd` expects that.
- [x] `app/plane/pops.gd`: a label for every successful tool.
- [x] New `tests/plane_status_test.gd` run from `tests/package.test.mjs`; `tests/home_test.gd` expects no gold.

### 3. The same on the web

- [x] `web/viewer/src/{motion,models,flight}.js`: same states, colors and labels. Recover running tools on a fresh snapshot. A stopped plane stays for its 5 red seconds, and one that left the roster is not working.
- [x] `web/viewer/tests/relay.test.mjs`, `flight-mode.test.mjs`: states, priority, labels, and a page opened while the plane that is not followed waits for a helper. Rebuild `web/relay/public/plane.html`.

### 4. Look and documents

- [x] Compare rendered trails for both agents in every state on desktop and web. Adjust colors that look alike.
- [x] `docs/guide.md`, `docs/iphone.md`, `web/README.md`, `CHANGELOG.md`.

## Validation

`npm test`, `npm run test:web`, `npm run test:e2e`, and [the scenarios](../../../../tests/test-plane-status-events.md).

## Risks

Labels can be too much text with several planes. If so, keep "command" and "helper" only. Early sign: the user turns **Event messages** off.

## Progress

- The web trail lasts under a second, so its dashes are shorter than on the desktop (0.42 s, not 1.5 s).
- The web render showed a question outliving a turn that stopped with it, and pale yellow and red. Both fixed.
- Evidence before review: `npm test` 62 passed, 1 skipped (Windows); viewer 83, relay 8, E2E 4 passed. The reader over 114 real Codex chats: 73 waits shown, 252 of 252 helpers counted once, no wait left at a turn's end.
- The first milestone is `b49db05`. After its review, on the web: at most eight planes with the red ones included, a red plane is taken over last, and a tab that missed events reads what still runs again. The unused `wind` value left the flight modes. `npm test` 62 passed and 1 skipped, relay 8, viewer 82 of 83 with one test that listed `wind`; fixed and passing. In the hosted page: dashes when opened during a wait, and no error when eight planes replace eight that stopped.
