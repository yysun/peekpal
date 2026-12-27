# Relay server and public Pages

Base 74465c86261ef63e499b3a358ccc02ce30add7a8. At RPD entry, the uncommitted Godot host, settings, Sites publisher, shared Plane stunt rules, start of the guides and web experiment already implement the prototype. Include these related changes and promote the web sources. Keep the untracked experiment out of the commits.

## Boundaries

A public demonstration must function without an account. The only transition to live work is deliberate top-level navigation. The dedicated private origin owns sign-in, activity and reconnection. A server administrator generates the viewer code on a trusted terminal. The browser exchanges it with its own server for a session cookie. The Mac uses a separate bearer key. Sites uses its own gateway. No existing data conversion or change to the native pairing format. SQLite is new opt-in state in a separate directory. Rotating keys replaces access only on that server. Revert by stopping the relay and returning to the prior checkout. Retain the database privately while deciding whether to restore it.

## Phased Tasks

### 1. Prove the two relay paths

- [x] Reuse the existing isolated checks for Node SQLite and authenticated push, and for a new owner-private Sites Worker with DB binding. A failed upgrade or failed two-agent delivery blocks calling that path live. No tests on user activity.

### 2. Give each audience a working entry point

- [ ] Copy the viewer and deployable relay into web/ with independent builds, tests, package commands and no dependency on experiments or a personal deployment. Preserve standalone offline HTML and the existing Sites API. Include the Mac publisher and shared desktop stunt code.
- [ ] Build a separate Pages output and manual Pages workflow. Deliver a labeled sample and Watch live dialog that accepts only a secure origin. Reject credentials, URL paths, queries, fragments and malformed input. Keep browser pairing on the selected origin.
- [ ] Check code expiry, single use, viewer revocation, WebSocket origin and access checks, publisher rotation, offline detection, live recovery and audience separation. Document install, pairing, privacy, recovery, public deployment and private Sites differences in the living docs.

### 3. Check the delivered surfaces

- [ ] TT runs the repository, web and relay suites and exercises the standalone archive outside the checkout.
- [ ] ET executes the matching story scenarios and npm run test:e2e. Record actual platform limits. GitHub publication and physical-device coverage are outside this local delivery.

## Compatibility during implementation

Concurrent experimental work added a voice status to Sites snapshots. The formal relay needs to accept the known status and volume only, discard them before storage, and reject audio and unrecognized fields. The existing experimental speech code and its docs remain separate in the worktree. Use the publisher captured before those changes for this story’s commit. The public handoff requires Lax cookies for returning top-level navigations, with same-origin validation retained on pairing and socket upgrades.
