# URL-only relay setup

Base 4f2afa4ab5267cc4b7c7dd33a4bd8cb04b5b5dc0. Existing unstaged Sites writer, phone, audio and docs changes overlap this work. Preserve them and isolate this delta. No schema or saved preference change. Legacy publisher, pair, temporary access and remembered credentials continue working. Roll back client first. Older servers need an upgrade for new enrollment.

## Phased Tasks

### 1. Authorize a Node publisher
- [x] In web/relay use existing SQLite access roles for bounded five-minute requests containing only a fresh Mac key digest and server-issued random command identifier. Reject browser requests and invalid inputs. Only the operator can approve. Require --replace if occupied. Atomically activate on proof of possession via HTTPS, invalidate stale grants on rotation, retain existing publisher until claim. Test CLI, HTTP, expiry, limits and legacy behavior against temporary SQLite.

### 2. Connect through Settings
- [x] Replace the key field with Connect and cancellable progress. Scope to exact workspace and URL, forbid redirects, cap waits and responses, validate codes before display. Use existing remember path only after authorization. On storage failure report recovery, including replacement after a successful remote claim.
- [x] For Sites reuse the private Git memory cache with a separate short-lived workspace/request socket and exact origin check. Codex prepares the local writer via provision-sites.gd even for an unsaved workspace, verifies owner-only deployment and guard (future new verifiers require private deployment before handoff, no live deployment in this story), and supplies service access via hidden stdin. Keep credentials out of commands. No new public Site route.
- [x] Exercise the real Settings flow with disposable credentials in web/relay/tests and tests/relay_phone.gd. Update listed guides and changelog. Verify with the relay suite and relevant desktop tests.

Reversible additions use the shipped credential cache, Keychain, HTTP and SQLite mechanisms. No new service dependency or feasibility probe. The main risk is authorizing the wrong Mac. Display only a locally formatted command and instruct the owner to compare it with their own Settings. A cancelled in-flight claim may have reached the server. Recovery requires an explicit replacement.

### 3. First connection on a cloud host without a console
- [x] Reuse the existing request and atomic approval check on server startup for PEEKPAL_APPROVE, limited to fresh requests on an unclaimed relay. Do not displace another live grant. Ignore invalid, stale, consumed or occupied configuration without printing the code or stopping service. Support explicit Node --env-file and dashboard environments. Ignore local relay .env in git. Display the cloud alternative and tolerate short gateway outages while polling. Document same-disk and expiry limits and test actual restarts against disposable storage.

## Evidence
b3bd7a3 Node CLI milestone. Approval and existing server tests passed on disposable SQLite.

AR risk: non-low — publisher authorization, credential storage and replacement.
AR review round: 1; reviewer: reused.
AR passed: no blocking architecture flaws

51fa2d1 Mac approval milestone. All four relay tests passed on the isolated milestone tree, including the Sites handoff.
AR risk: non-low — startup approval, publisher replacement and persistent credentials.
AR review round: 2; reviewer: reused.
AR passed: no blocking architecture flaws

fb752a4 Cloud milestone. Isolated relay tests 5/5, including CLI, restart, occupied relay and live grant checks and retry after gateway outage. Existing owner-only Site version 9 read-only verification showed an active feed, both reader fields and WebSocket heartbeat advancement confirmed by HTTPS.

CR risk: non-low — persistent authorization, publisher replacement and private Sites access.
CR review round: 1; reviewer: reused.
CR passed: no major findings

0fc5cfb addressed the non-blocking WebSocket baseline finding. A new browser could see the previous workspace during the next second. The targeted approval test now checks the old flight before claim and an empty baseline immediately after. Passed.

CR risk: non-low — publisher replacement and workspace isolation.
CR review round: 2; reviewer: reused.
CR fixed: stale WebSocket snapshot after publisher replacement; rerun result passed.

TT: node --test --test-concurrency=3 tests/{settings,pairing,phone-settings}.test.mjs web/relay/tests/*.test.mjs web/viewer/tests/relay.test.mjs passed 28/28, 0 skipped. Node 22.23.4 on macOS, headless Godot, disposable SQLite, mock Keychain and private gateway. Extracted peekpal-relay-cloud.tgz, installed from lockfile offline and ran npm test, 3/3 passed. The local source archive includes the Dockerfile and viewer. No docker build, real cloud deployment, new live Site, release or physical phone trial.

ET: node --test web/relay/tests/{phone,approval,startup,server}.test.mjs passed 4/4, 0 skipped. Scenarios 1 and 3 ran Settings on Godot 4.8 with stub Keychain, real CLI and an isolated guarded Worker. Checked cancel, workspace mismatch, expiry, wrong destination, restore, phone fallback and Stop. Initial test looked for the word Codex in the copied text rather than the visible instruction. Corrected the test to inspect both fields and reran. Scenario 2 covered CLI refusal and --replace, HTTP and WebSocket handover, independent browser pairing. Scenario 4 covered expired startup code, active grant, occupied relay, .env and injected environment on actual process restarts. The phone test retried a simulated 503.
