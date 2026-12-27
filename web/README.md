# PeekPal Plane for the browser

From the repository root, run `npm ci --prefix web/viewer` and `npm --prefix web/viewer run build`. Open **web/dist/offline/PeekPal.html** in a WebGL 2 browser. That single file contains the renderer, map, flight, sample activity and font. It runs offline and reads no local sessions.

A six-step demo loops every 48 seconds over the Mediterranean. Blue planes represent Codex and orange represents Claude Code. Tap any plane to bring it to the front and roll it. Tap the striped balloon to pop it. Both the offline and live viewers reframe the planes when the window changes size or the phone rotates. Short landscape screens place the activity beside the status badge. The map coordinates and mouse hint appear when there is room beside the flight controls.

| Control | Action |
| --- | --- |
| Drag | Orbit the formation |
| Pinch or scroll | Zoom |
| R | Reset camera |
| Space | Pause or resume |
| N | Next sample |
| A | Roll the formation |

## Public Pages demo

Run `npm ci --prefix web/viewer` and `npm run build:pages` from the repository root. Serve just `web/dist/pages/index.html` on GitHub Pages, a static Site or any HTTPS host. The manual GitHub Pages workflow uses this file alone. Never upload a workspace, SQLite database, local configuration or publisher key as public content.

Visitors see a sample flight. **Watch live** takes them to a private relay they specify. Enter the HTTPS origin only, for example `https://relay.example.org`. Check the destination before entering a pairing code. The public demo collects no credentials and never requests a private feed. It saves only the validated origin in localStorage when you select **Open relay**. Confirm it each visit, enter a different address or choose **Forget address**. Browsing still works if storage is blocked.

## Live preview on a phone

[Run your own Node relay](relay/README.md) or deploy a private Site. Open the relay in the phone browser. A self-hosted relay asks for a one-time code from its administrator. A private Site uses the owner's ChatGPT sign-in. Keep the Mac awake and online. The two devices can use different networks.

On the Mac open **Settings → Relay**. Enter your HTTPS origin and the corresponding publisher key or Sites service token. Choose **Save and connect**. If this workspace is already sharing temporarily, keep its address and leave the key blank to remember the current authorization. A different address needs its own credential. Never paste the publisher key into a browser.

The private workspace preference under `~/.peekpal/skills/` stores the origin and an identifier. macOS Keychain holds the credential. Reopening the same workspace restores it after login, until the service revokes it or you stop sharing. No login item starts. Stop sharing also removes saved access. A paired iPhone learns the destination on its next direct connection. See [Watch away from Wi-Fi](../docs/iphone.md#watch-away-from-wi-fi).

The visible Mac viewer sends updates directly over HTTPS. Leave it running in the authorized workspace. Any desktop view works. The phone app and the browser can watch at the same time. The browser reconnects on open, after a network interruption and when the tab returns to the foreground. The browser stores no pairing in localStorage. The private Node relay sets an HttpOnly session cookie.

The Mac footer shows **Sites live** or **Relay live** once the server accepts an update. Switching to another folder pauses sharing and requests removal of the last sample. Return to the original folder to resume, or lock the desktop viewer to that project. **Settings → Stop Sites sharing** or **Stop Relay sharing** clears the session authorization and requests deletion. Closing the window stops updates. After 15 seconds without an update, the browser shows **OFFLINE**.

**LIVE** means the reader is available. Standing by means no active work. **PAUSED** means the reader is unavailable. Each active task or unanswered question keeps its own plane, up to eight planes. A single agent can have two tasks in flight. During standby, a single plane cruises.

### Headlines and topics

The current headline comes from the same display snapshot as the iPhone, even without a paired phone. When a local summary is available, the browser shows its headline and up to four topic names. With summaries off, the Mac sends the visible agent update. Tap the headline for its full display text and topic names. While there is no headline, the browser shows activity status. Reopening the page restores the current update. Brief intermediate updates between snapshots may be skipped.

The lettering uses solid WebGL meshes made from fonts available on the viewer. The headline and topics approach along the flight path and scale together to fit the screen. Tap the lettering to open the full text. When several tasks fly, four pulsing dashes mark the plane that spoke the current headline for up to six seconds. A question or another label takes priority. The speaker uses the existing temporary task number.

### Sound effects

Tap the speaker button to hear the Godot engine, wind, start, manual stunt, gust, commit and balloon effects. Sound starts off on each page load and stops when you pause or leave the tab. The live viewer includes no music or spoken audio.

### How the planes react

Godot uses the same event filter and stunt rules as the iPhone Plane scene. Each task has its own count of successful commands.

| Event | Reaction |
| --- | --- |
| New task or successful edit | Wing waggle |
| First successful command in a task | Barrel roll |
| Third successful command | Loop |
| Failed tool | Warning and crosswind |
| Task stopped | Tumble |
| Open question | ? → ?? → ??? and a pulsing ? until cleared |
| New commits | Balloon |

Tap a plane for a stunt. Tap again while it flies to queue another. On the third in a chain, up to two nearby free planes join in. Airshow runs the full 32-move deck. The hosted build samples Godot’s own flight paths at 60 Hz. Shuffle order, wind direction and rendering timing are local to each viewer.

### Privacy and authorization

Each relay supports one active Mac feed. Keep the Site owner-only. The desktop viewer uses its existing reader, including its Git worktree and account checks. It sends reader availability, agent and tool categories, counts of active tasks, pending questions, starts and endings, questions asked and cleared, tool starts and completions, successful edits, failures, model replies, follow-ups and commits, a random run ID and a sequence number. The headline and topic names can reveal agent replies and private project details. User messages, tool labels, command arguments, project paths, topic evidence and account IDs are never added as separate fields. The Worker overwrites one D1 row. A five-second heartbeat keeps it current. Each sample includes up to eight temporary task numbers and the latest 32 ordered event types, categories and stunt cues. Original session IDs stay on the Mac. The browser starts at the current position when opening or reconnecting. It can miss earlier events after a gap of more than 32 events. Like the native view, each plane queues one follow-up maneuver and gives a loop priority. After 15 seconds the API hides the stale row and accepts a new run. A restarted viewer retries while the previous run expires.

### Private Sites deployment

Create an owner-private Worker Site with a new project ID and the D1 binding `"d1": "DB"`. From `web/relay/`, copy `build.mjs`, `public/plane.html`, `src/schema.mjs`, `src/worker.mjs` and `drizzle/` into its checkout, preserving those paths. Build there with `node build.mjs --push` and publish privately. Sites uses its own sign-in and database. Its Worker reads D1 during each bounded WebSocket subscription and pushes changes to the browser. The browser renews the connection and falls back to HTTP when an upgrade fails. Keep the Node server and local authorization helper out of that checkout.

Ask Codex to authorize the specific workspace and Site. Verify the sole owner and exact live URL with Sites get_site. Run `/bin/sh /path/to/web/relay/authorize.sh https://YOUR-SITE.YOUR-ACCOUNT.chatgpt.site` from that folder in a TTY. Send only that Site’s existing service token on hidden stdin followed by a newline. Never save or display the token. Reopen PeekPal for that workspace. This helper starts a temporary session lasting up to 24 hours or until a reboot or stop. To keep it, choose **Settings → Relay → Save and connect** on the Mac. A remembered destination takes precedence. Stop it before running the helper for another server.

## Development

The [viewer](viewer/src/) and [relay](relay/src/) each have their own package, lockfile and tests. Edit the HTML template in `viewer/src/page.html` and the rendering entry point in `viewer/src/flight.js`. The browser and server use the same packet validation in `relay/src/schema.mjs`. The Node CLI stays at `relay/server.mjs`. Only authenticated requests can retrieve the live page through the relay. Keep its `public/` directory behind the relay.

Run these commands from the repository root after installing the viewer dependencies.

| Build | Command | Generated file |
| --- | --- | --- |
| Offline demo | `npm --prefix web/viewer run build` | `web/dist/offline/PeekPal.html` |
| Public demo | `npm run build:pages` | `web/dist/pages/index.html` |
| Private viewer | `npm --prefix web/viewer run build:live` | `web/relay/public/plane.html` |

For the complete suite use Node 22.13 or newer, Godot 4.8 and FFmpeg on macOS. Run `npm ci --prefix web/viewer`, `npm ci --prefix web/relay`, `npm --prefix web/viewer run build:live` and `npm run test:web`. Only the live build needs Godot and FFmpeg. Rebuild and commit the live HTML when changing rendering, transports or embedded assets so Node hosts can run without the viewer build tools.
