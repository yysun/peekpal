# Relay quickstart

Git base 0fc5cfb958b9c0162928161274fd3c296975ad75. The entry worktree includes uncommitted audio, iPhone and prior approval docs changes, particularly in web/relay/src, tests, READMEs and .docs. Isolate this delta and retain those edits. No change to stored formats. Existing CLI pairing and older clients remain supported. Rollback removes the Mac pairing action and extra endpoint. Previously deployed services are independent.

## Phased Tasks

### 1. Document private setup
- [x] Replace the earlier Render proposal with a short provider-neutral walkthrough in web/relay/README.md, as chosen by the owner. Show source installation, one process, HTTPS origin, durable disk, first approval and verification. Exercise the documented commands locally with a simulated HTTPS proxy host, disposable disk, secret-free startup and restart. No hosting or template.

### 2. Pair a viewer from the Mac
- [x] Reuse SQLite pair issuance and consumption. Add an exact native-only POST on Node with current publisher verification in the issuance transaction. Reject browser headers, queries, viewer credentials, invalid and superseded publishers. Invalidate unused Mac codes on publisher rotation. Test access boundaries, replacement, expiry, one use, revocation and existing CLI.
- [x] Add Pair browser to the live Node workspace panel. Pin to the authenticated connection, validate code shape, bound response and timeout, refuse redirects. Clear display and discard late replies on context changes, stopping, closing or expiry. Keep Sites and phones separate. Show actionable failures for older relays.
- [x] Exercise Settings against a disposable Node relay and browser form. Update pairing page, guides, index and changelog with setup, disk and host constraints and approval steps. Run the relay, desktop and web compatibility suites.

### 3. Give Codex a private Sites setup guide
- [x] Extract the existing private Sites procedure into web/relay/SITES.md. Link the Mac request and docs to the runbook. Check the exact request text and helper handoff on fixtures. This documentation and copy change leaves deployment and credentials unchanged.

The main risk is sending the publisher key to an edited address. Build requests from the existing connection only. The extra privilege allows trusted publishers to invite read-only viewers. The owner retains CLI revocation. Render-specific schema and button checks superseded by the owner’s explicit instructions-only decision.

## Evidence
AR risk: non-low — cloud configuration, persistent storage and expanded publisher privileges.
AR review round: 1; reviewer: reused.
AR passed: no blocking architecture flaws

AR risk: non-low — publisher permissions and browser access.
AR review round: 2; reviewer: reused.
AR passed: no blocking architecture flaws

The owner chose provider-neutral instructions only. The disposable Render proposal is excluded. Simulated the guide build, startup, foreign Host rejection and three process launches against one temporary SQLite database with loopback binding and a proxy Host. Approval was required and restored. Milestone 617c285 added the native Node endpoint and form instructions, verified with invite.test.mjs.

AR risk: non-low — private Sites access and credential handling.
AR review round: 3; reviewer: reused.
AR passed: no blocking architecture flaws

fe0c9ce Mac pairing, tests and private Sites runbook. Isolated headless phone.test.mjs passed with real browser form, single-use code, cancellation and Sites request checks. The first attempt to include an extra AGENTS.md link was rejected by automatic review. The link was removed, the file restored and the milestone committed without it.

CR risk: non-low — browser access, publisher credentials and private Sites setup.
CR review round: 1; reviewer: reused.
CR passed: no major findings

Follow-up coverage adds a mismatched project and malformed reply specifically on browser invitation. Added explicit Sites token creation/rotation instructions.

a750adc invitation checks passed in phone2.log using headless Godot. Clarified that npx already launches the Mac app, but the current public 4.2.0 tag checked via git ls-remote lacks the Relay tab. Sites guide uses the launcher’s own runtime lookup. Isolated fe0c9ce archive passed 6/6 relay tests. Extracted Node source archive installed offline and passed 4/4. Local Worker build produced a syntax-checked server module with the disposable manifest intact. Guide link checks passed. No paid hosting, push or live deployment.

CR risk: non-low — publisher credentials and browser access.
CR review round: 2; reviewer: reused.
CR fixed: pairing coverage and private Sites setup guidance; rerun result passed.
Both root guides recommend Node 22.13+ for the development command, which uses import.meta.dirname.

TT: node --test --test-concurrency=3 tests/{settings,package,pairing,phone-settings}.test.mjs web/relay/tests/*.test.mjs web/viewer/tests/relay.test.mjs passed 32/32, none skipped. Includes local npx package invocation, headless Godot and both readers. Node 22.23.4 and Godot 4.8 on macOS.

ET: 1. Ran the documented install and start commands with a simulated proxy Host and isolated disk across 3 starts. Wrong host rejected and first approval required, saved publisher reused after restart. 2–4. node --test web/relay/tests/{invite,phone,startup}.test.mjs passed 3/3. Includes Mac Settings to real pairing form and reuse denial, read-only permissions, wrong workspace, stale callback, invalid response, expiry, owner protection, CLI, phone fallback, Sites request text and guarded handoff. Verified guide anchors, runbook shell syntax, local Worker build. No real iPhone, live account, deployed cloud or browser UI trial. Test Keychain and Sites gateway simulated.
