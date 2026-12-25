# Native iPhone sharing
Base f74bd2303474ffe3a3651d2044122d0dc13a6e52. The user retained a standalone Pair button and superseded the earlier exclusion of Settings after seeing no labels on the phone. Merge main b1f336e into this worktree and reuse its existing Messages settings. Phase 2 proved reconnect on a real iPhone. The failure to retain trust after host exit warrants storing the new explicit pairing. One private record per physical workspace. No change to existing story/settings formats. Replace the development-only headless ticket workflow with the same viewer entry point. Roll back both endpoints together after forgetting trust.
## Phased Tasks
### 1. Make sharing part of the normal viewer
- [x] Reuse common/host.gd's session and attach one Pair iPhone button with a contextual confirmation dialog, no separate iPhone settings panel. Move the Godot transport and projection into the skill. Bind and advertise only while enabled, retry on Wi-Fi return, stop Bonjour on exit. Scope to Mac, one workspace at a time. Use the existing private atomic file writer for a Mac certificate, key, token verifier and user sharing choice. Handle save errors, pause and forget. Keep the standard agent launcher and provide Finder access for the local trial.
### 2. Keep both devices paired
- [x] Replace terminal actions with one shared comparison value bound to the pending certificate and random candidate. Require both approvals. Keep a pin and random credential under private iOS Application Support, outside Documents. Probe actual iOS storage and cold restart within two builds before widening changes. Keep old temp records inert, no migration. Retry discovery without silently trusting replacement servers. Fail closed on bad data.
### 3. Verify and explain
- [x] Adapt experiments/iphone staging and tests to the actual Pair button. Run projection, unauthorized status, rejection, timeout, persistence, restart, pause/revoke checks, npm test and npm run test:e2e. Use isolated fixtures from both local sources. Exercise signed iPhone, fresh phone process, full Mac viewer shutdown/reopen, lock, live activity and FPS. Document no-terminal setup, permissions, privacy, lifecycle, limits and recovery in docs/iphone.md, index and linked docs.


## Messages after the first device trial
Superseded by mirroring below. Initially the user selected “Show activity labels only, keep messages private”. Reuse main's effective Your messages (On and Cue both show go!, Off hides it), Tool labels (generic categories only) and Event messages. Sync these booleans on connect and changes. Derive labels locally on the phone. No prompts, progress, final answers, paths or tool text cross the network. No new setting, no renewed pairing. Test switches, reconnection and the updated phone. This supersedes the proposed text previews.

## Verification
- 9fce48b merged main into this worktree. fea65a4 added private label controls, avoided inheriting a reader pipe at Bonjour startup, and prevented revocation being undone from a second window.
- Projection, two-endpoint trial including duplicate windows, 37 unit/integration tests and 4 desktop E2E cases passed. One Windows-only case skipped on Mac.
- Signed iPhone 13 Pro Max at N=82. The first label run measured 1755 frames in 60022 ms (29.24 FPS). After the host startup fix, 1796 in 60004 ms (29.93 FPS). Confirmed a generic command caption on the phone. Before locking, 27 of 29 post-draw returns took less than one second, median 167 ms. Two took 1233 ms while the suites ran. The controlled trial returned all eight in 28–33 ms.
- iOS lock state true from 12:33:27 through at least 12:34:07. Disconnected, resumed, connected and acknowledged fresh events at 99 ms. The user confirmed Back to Live. No OS reboot.

## Device retest
- [ ] The post-unlock run returned all 22 events in 66–198 ms but only reached 29.13 FPS. Retain terrain N=82. Reduce phone-only 3D work from 4x MSAA to 2x at 85% linear render scale, leaving the interface at native resolution. Check one clean foreground minute with new activity and rerun the device tests before keeping this change. Record any visible compromise.

## Mirror Mac display
- [ ] The user saw only command and explicitly requested that the iPhone match the Mac settings and mirror the Mac app. User explicitly included Claude Code after asking about scope. In direct mode send new, already filtered progress from the desktop reader as headlines. Follow effective Your messages (On preview, Cue go!, Off neither), Tool labels (filtered labels including file or command excerpts only when on) and Event messages independently. Use the same Plane rendering and remove phone-only generic results. Clear hidden words on change, clear headlines on disconnect. When Codex is paused for mixed accounts, keep eligible Claude Code activity live. No final answers, raw session dictionaries, tool outputs, model requests or playback. Gate new fields on a versioned request by the updated authenticated iPhone, leaving old builds metadata-only for both sources. Existing paired trial user explicitly chose this update. Warn at first pairing and document. Exercise combinations, privacy and visible text on the phone.

- [ ] Apply one shared display policy to both sources after translation. Retain reader ownership checks. Record the rule in AGENTS.md.

- [ ] Fix reproduced missing Chinese glyphs with the existing local OFL Noto Sans SC fallback in the phone experiment. Verify a live mixed-language headline on device.

## Four points
- [ ] The user requested the four points beside the Mac headline. When the Mac has a story, mirror its headline and up to four displayed topic names as one update, including the current snapshot on reconnect. Never include evidence, quotes, project context, change details or outstanding tasks. Do not send raw progress while Mac story mode is active. Use existing Plane rendering and clear on reset or switch. Keep model invocation out of phone integration and test with local fixtures only. This supersedes live-only delivery for the current visible story snapshot.
