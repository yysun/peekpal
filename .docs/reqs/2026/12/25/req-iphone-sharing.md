# Pair once in PeekPal

> One pairing now covers every project. See [one pairing for the whole Mac](../27/req-share-whole-mac.md).
A developer currently starts two terminals, compares two values and loses trust whenever the Mac process exits. Make a phone a usable second screen for the same workspace across restarts.

- [x] Sharing is off by default. The normal macOS PeekPal viewer offers one Pair iPhone button, alongside main’s Settings screen, shows pairing/connection state and supports stopping, resuming and revoking access for that workspace. No Terminal, IP entry or Xcode for routine use.
- [x] Both devices show one matching code and require explicit confirmation before sharing. *(Superseded on 2026-12-25: the Mac shows the code at once and only the phone confirms. The user accepted that another device on the Wi-Fi could answer first while the pairing window is open.)* A wrong host or second viewer cannot inherit the connection. Preserve encrypted streaming of approved display fields, live-only events and Git celebration with the existing reader. Retire temporary pairing without importing it.
- [x] After both apps restart, including reopening PeekPal for the same workspace after Mac startup, recover without a code and rediscover the address. Retain phone lock recovery. Stopping survives restart and another workspace stays private.
- [x] Test on the actual iPhone with real activity. Preserve the sub-second receipt-to-draw acknowledgement and 29.4+ average FPS over a foreground minute at N=82. Test cold host process relaunch without rebooting the user's computer.
- [x] Publish a beginner-to-operation Markdown guide in docs with architecture, pairing and reconnect diagrams, troubleshooting and installation boundaries.

One active workspace and one phone on trusted Wi-Fi. No cloud, history sync, extra models, Windows hosting or app-store distribution. No background monitoring outside PeekPal. No login item. Replace Phase 2 terminal pairing, temporary trust and 30-minute limit. Supersede its REQ/plan on those points and replace .docs/iphone-live-plane.md with docs/iphone.md. Update the docs index, skill guide, README files and skill privacy notes.


The initial labels-only decision was superseded by the user's request for the same messages and headlines as the Mac.

## Mirror Mac display
- [x] The user saw only command and explicitly requested that the iPhone match the Mac settings and mirror the Mac app. User explicitly included Claude Code after asking about scope. In direct mode send new, already filtered progress from the desktop reader as headlines. Follow effective Your messages (On preview, Cue go!, Off neither), Tool labels (filtered labels including file or command excerpts only when on) and Event messages independently. Use the same Plane rendering and remove phone-only generic results. Clear hidden words on change, clear headlines on disconnect. When Codex is paused for mixed accounts, keep eligible Claude Code activity live. No final answers, raw session dictionaries, tool outputs, model requests or playback. Gate new fields on a versioned request by the updated authenticated iPhone, leaving old builds metadata-only for both sources. Existing paired trial user explicitly chose this update. Warn at first pairing and document. Exercise combinations, privacy and visible text on the phone.

- [x] Apply one shared display policy to both sources after translation. Retain reader ownership checks. Record the rule in AGENTS.md.

## Four points
- [x] The user requested the four points beside the Mac headline. When the Mac has a story, mirror its headline and up to four displayed topic names as one update, including the current snapshot on reconnect. Never include evidence, quotes, project context, change details or outstanding tasks. Do not send raw progress while Mac story mode is active. Use existing Plane rendering and clear on reset or switch. Keep model invocation out of phone integration and test with local fixtures only. This supersedes live-only delivery for the current visible story snapshot.

- [x] When the user started Claude Code before the phone came back, two current headlines were announced on the Mac but neither reached the phone. Mirror the reader’s current visible headline on connect in direct mode too, then follow the host’s display call. Restore only the current headline. No replay of previous events or typed messages. Test when a live source precedes the connection and when new messages arrive later.

- [x] The user requires a single Mac display decision. Supersede separate narrator/reader subscriptions with the Mac host’s actual live presentation call for a headline and points, including clears. Forward the events accepted by host.receive. Keep transport projection and existing app privacy controls. Send the last presented headline on reconnect. Remove phone-side headline scheduling. The companion remains native live Plane. The user approved use of the already selected Mac Ollama for PeekPal headlines and points.

- [x] Force a fresh connection manually from either side, even while Live, without forgetting or replacing credentials. Show Connect when unpaired on the phone and explain the Mac action. Keep Forget separate and protect Forget Mac from accidental taps. Missing credentials still require mutual pairing.
