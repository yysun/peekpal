# Relay server and public Pages

Base 74465c86261ef63e499b3a358ccc02ce30add7a8. At RPD entry, the uncommitted Godot host, settings, Sites publisher, shared Plane stunt rules, start of the guides and web experiment already implement the prototype. Include these related changes and promote the web sources. Keep the untracked experiment out of the commits.

## Boundaries

A public demonstration must function without an account. The only transition to live work is deliberate top-level navigation. The dedicated private origin owns sign-in, activity and reconnection. A server administrator generates the viewer code on a trusted terminal. The browser exchanges it with its own server for a session cookie. The Mac uses a separate bearer key. Sites uses its own gateway. No existing data conversion or change to the native pairing format. SQLite is new opt-in state in a separate directory. Rotating keys replaces access only on that server. Revert by stopping the relay and returning to the prior checkout. Retain the database privately while deciding whether to restore it.

## Phased Tasks

### 1. Prove the two relay paths

- [x] Reuse the existing isolated checks for Node SQLite and authenticated push, and for a new owner-private Sites Worker with DB binding. A failed upgrade or failed two-agent delivery blocks calling that path live. No tests on user activity.

### 2. Give each audience a working entry point

- [x] Copy the viewer and deployable relay into web/ with independent builds, tests, package commands and no dependency on experiments or a personal deployment. Preserve standalone offline HTML and the existing Sites API. Include the Mac publisher and shared desktop stunt code.
- [x] Build a separate Pages output and manual Pages workflow. Deliver a labeled sample and Watch live dialog that accepts only a secure origin. Reject credentials, URL paths, queries, fragments and malformed input. Keep browser pairing on the selected origin.
- [x] Check code expiry, single use, viewer revocation, WebSocket origin and access checks, publisher rotation, offline detection, live recovery and audience separation. Document install, pairing, privacy, recovery, public deployment and private Sites differences in the living docs.

### 3. Check the delivered surfaces

- [x] TT runs the repository, web and relay suites and exercises the standalone archive outside the checkout.
- [x] ET executes the matching story scenarios and npm run test:e2e. Record actual platform limits. GitHub publication and physical-device coverage are outside this local delivery.

## Compatibility during implementation

Concurrent experimental work added a voice status to Sites snapshots. The formal relay needs to accept the known status and volume only, discard them before storage, and reject audio and unrecognized fields. The existing experimental speech code and its docs remain separate in the worktree. Use the publisher captured before those changes for this story’s commit. The public handoff requires Lax cookies for returning top-level navigations, with same-origin validation retained on pairing and socket upgrades.

## Implementation evidence

- Local milestone 873393e. The initial static artifact, Node tests, offline and private builds passed. The private deployment accepted authenticated WebSocket pushes for both fixture types and a stop request.
- Review identified delayed same-run data after stop and stale stop after resume. Retain the run and sequence with a null snapshot for the existing lease. This removes the displayed payload, prevents old writes during the lease and lets a new run take over immediately. No new table or data migration.
- Local milestone 94d21f4. Added the ordering regression test and fixed the shared Node and Sites handler. Rebuilt the standalone package and redeployed the new private Site. The packaged worker matches this commit.

## Tests and delivery checks

- Repository suite on the desktop publisher before unrelated experimental edits passed 55 tests. The Windows-only test was skipped. A clean source copy of the final implementation passed 34 web tests, 2 relay integration tests and 4 desktop end-to-end tests. The extracted Node archive passed its standalone server integration test with bundled dependencies.
- Scenario 1. Served the static artifact at /peekpal/ in the in-app browser at phone width. The sample flight and Watch live rendered, Cancel returned to the demo, a query was refused and a valid origin opened the private sign-in page. Static checks covered invalid URLs and private content.
- Scenario 2. Paired a disposable browser through the private server and saw Waiting for Mac. The packaged server test checked code consumption and expiry, access checks, restart, revocation, push, key rotation and offline expiry.
- Scenario 3. The isolated desktop reader sent Codex and Claude Code activity to a paired client with polling disabled. Tests exercised switching, pauses, reconnects, stop, stale updates and competing publishers. Desktop end-to-end tests passed.
- Scenario 4. The new owner-private deployment at https://peekpal-relay.eric-sun739956.chatgpt.site required sign-in. After the final deploy a separate Godot fixture sent both sources to an authenticated WebSocket. Stop reached the socket and a follow-up read returned an empty feed. No real workspace or existing Mac destination was changed.
- The GitHub workflow is manual and has not run. No physical iPhone or Windows testing. The Docker engine was unavailable. The standalone package was tested directly on Node.

## Independent review

AR risk: non-low — cross-origin navigation, private sessions and hosting.
AR review round: 1; reviewer: new.
AR passed: no blocking architecture flaws.

CR risk: non-low — publisher isolation, credential handling, persistent relay and public packaging.
CR review round: 1; reviewer: reused.
CR blocked: stale same-run clears and replay after stop.

The reviewer reproduced an older clear erasing a newer snapshot and late activity restoring a stopped feed. The second review rechecked 11 transitions after 94d21f4.

CR risk: non-low — ordering and privacy of shared activity.
CR review round: 2; reviewer: reused.
CR fixed: stale clears and delayed updates rejected during the lease; rerun result passed.
