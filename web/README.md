# PeekPal Plane for the browser

One Three.js viewer powers the GitHub Pages demo and the private live viewer. Use a WebGL 2 browser. [Build commands and output paths](#development) are below.

| To do this | Open | What happens |
|---|---|---|
| Try or share Plane | [GitHub Pages demo](https://yysun.github.io/peekpal/) | A sample flight runs without the desktop app. **Watch live** opens a private relay you choose. |
| Watch a workspace | Your private relay’s HTTPS address | The relay authenticates viewers and serves `public/plane.html` with current activity, 3D headlines and optional audio. |

The eight-step demo loops every 64 seconds over the Mediterranean. A red trail marks a failed command and a yellow trail marks a question. **Get PeekPal** opens the desktop setup instructions. Blue planes represent Codex and orange represents Claude Code. Tap any plane to bring it to the front and roll it. Tap the striped balloon to pop it.

Country names follow the terrain. Up to seven cities show a name and a white dot, with large ones first. Large cities have a ringed dot and a bolder name. The lower left shows the city nearest the flight. The map and names come from the same local data as the desktop viewer.

Plane draws up to 60 frames per second during work, questions, airshows and manual controls. After 30 quiet seconds it drops to 30 FPS. A new headline or a tap brings it back up. An unattended demo also settles to 30 FPS while the sample flight keeps playing.

Both the demo and live viewers reframe the planes when the window changes size or the phone rotates. Short landscape screens place the activity beside the status badge. The map coordinates and mouse hint appear when there is room beside the flight controls.

| Control | Action |
| --- | --- |
| Drag | Orbit the formation |
| Pinch or scroll | Zoom |
| R | Reset camera |
| Space | Pause or resume |
| N | Next sample |
| A | Roll the formation |

## Install Plane

Open the HTTPS address you want the icon to launch. Choose **PeekPal Demo** for the [sample flight](https://yysun.github.io/peekpal/) or sign in on your private relay for **PeekPal Live**. If you used **Watch live**, open the relay in your usual browser before installing. These are separate apps.

| Device | Install from the browser |
| --- | --- |
| Mac | Safari → File → Add to Dock, or use Chrome’s install menu |
| Windows | Use the install option in Chrome or Edge |
| iPhone or iPad | Safari → Share → Add to Home Screen. Enable **Open as Web App** if offered |
| Android | Chrome → menu → Add to Home screen → Install |

Each app gets updates from its own address on a fresh launch. If tapping the icon resumes the old flight, reload or fully close and reopen it. No reinstall is needed.

- **Demo** checks for a fresh sample on launch and when you return to the app. It leaves the current flight running. After a successful online visit, the last complete sample can open offline if the browser retained it. If it looks outdated, reconnect and reload. As a last resort, clear the demo site’s data, which also removes saved preferences and can affect other projects on that host.
- **Live** needs a connection and your own relay deployment. Its owner must deploy updated viewer files to the same address. A public release alone cannot upgrade it. The app never caches private activity or voice clips for offline use. Sign in or pair again if the installed app requests it.

## Public Pages demo

This step is optional. For live viewing, open the private relay URL directly.

Run `npm ci --prefix web/viewer` and `npm run build:pages` from the repository root. Serve the contents of `web/dist/pages/` together on HTTPS. Keep the trailing slash on the project address. The workflow tests the public files and deploys the tagged commit when a stable GitHub release is published. Manual dispatch is also available. Configure GitHub Pages for Actions and allow the release tags in the github-pages deployment environment. Never upload a workspace, SQLite database, local configuration or publisher key as public content.

Visitors see a sample flight. **Watch live** takes them to a private relay they specify. Enter the HTTPS origin only, for example `https://your-site.your-account.chatgpt.site`. Check the destination before signing in. The public demo collects no credentials and never requests a private feed. It saves the validated origin in localStorage when you select **Open relay**. Confirm it each visit, enter a different address or choose **Forget address**. Browsing still works if storage is blocked.

## Upgrading Relay

**Before updating either side**, decide whether to leave sharing on. The computer sends [filtered activity](#privacy-and-authorization) even when nobody is watching. By default this includes the start of your requests. Choose **Settings → Messages → Your messages → Off** to exclude request headlines. Choose **Settings → Relay → Stop** to pause uploads across restarts.

1. **Update the relay and its live page first.** For [self-hosted Node](relay/README.md#cloud-hosting), redeploy and restart on the same origin and persistent disk. For an existing private ChatGPT Site, update the Worker and apply the pending database migration together.

   > Update my existing private PeekPal Site and live viewer to the latest release of GitHub `yysun/peekpal`. Follow `web/relay/SITES.md`. Keep the same Site, owner-only access, data and credentials.

2. Close and [relaunch PeekPal on the computer](../docs/guide.md#from-a-terminal). Reload the browser viewer and [rebuild the iPhone app](../docs/iphone.md#developer-setup) if you use it. Updated viewers require WebSockets even when muted. An old relay or a network that blocks WebSockets can prevent all live updates.
3. To share one project, close other PeekPal windows and lock the one you want. If you paused sharing, choose **Settings → Relay → Start** when ready. Connect your paired iPhone directly to the computer over Wi-Fi once to refresh its access. Check that a new update reaches each viewer over Relay.

## Live preview on a phone

[Ask Codex to connect your private Site](#private-sites-deployment) on the computer. In a browser, open the link Codex gives you and sign in with the owning ChatGPT account. For the iPhone app, pair with the computer over Wi-Fi once. Both show the project in the desktop window.

```mermaid
flowchart LR
    Demo["Static demo"] -->|"Watch live opens a new origin"| Browser["Private HTML viewer"]
    Mac["Godot on the computer"] -->|"HTTPS snapshots"| Relay["Owner's relay"]
    Relay -->|"WebSocket events and binary speech"| Browser
    Mac -->|"Preferred direct Wi-Fi"| Phone["Paired iPhone"]
    Relay -->|"WebSocket events and binary speech"| Phone
```

Keep the computer awake and PeekPal running. The [iPhone app](../docs/iphone.md#watch-away-from-wi-fi) tries Relay immediately without Wi-Fi. Otherwise it gives direct Wi-Fi a head start. It returns to Wi-Fi automatically in the foreground. **Wi-Fi** and **Relay** beside **LIVE** identify the active connection. With **Voice** above zero the phone requests live speech over either link. [Background playback](../docs/iphone.md#listen-with-the-screen-locked-device-trial) defaults to on with Music above zero. Relay playback can use mobile data while locked.

### Approve the computer once

Codex sets up publishing for this computer. It covers every project the desktop window follows. You can leave Settings closed. A running viewer picks up the connection automatically. The private preference under `~/.peekpal/skills/` records the destination, an identifier and your Stop choice. macOS Keychain or Windows account protection (DPAPI) secures the credentials. Opening PeekPal in any project restores the connection. No login item starts.

A private Site can accept a Mac and a Windows PC with distinct keys. The updated iPhone app receives both feeds and plays overlapping speech in turn. Browsers and older phones follow one publisher at a time. Windows using the same key still wait until the current window stops or goes 15 seconds without an upload. To keep a particular project on screen, stop Relay on the other computer and lock the window you want. During a burst the browser shows the newest headline and up to 32 recent activity cues in order.

**Settings → Relay** shows **Sites live** after the first accepted update. **Stop** requests a clear and keeps sharing off across restarts and credential changes until **Start**. **Advanced → Forget** also deletes the local credentials, including the publishing key. It opens an empty address field. Enter a replacement URL or leave it blank for Codex. Reconnecting a forgotten Site requires authorizing a new publishing key.

If automatic setup is unavailable, use **Advanced**, enter your Site’s HTTPS origin and choose **Connect**. Send **Copy request** to Codex on this computer and keep Settings open for up to five minutes. Editing the address, closing Settings or choosing **Cancel** cancels the request. The old destination remains active until the replacement is verified and saved.

The desktop viewer sends updates directly over HTTPS in any desktop view, even while minimized. The phone app and the browser can watch at the same time. The browser reconnects on open, after a network interruption and when the tab returns to the foreground. The browser stores no pairing in localStorage.

**To share one project, close other PeekPal windows and lock the remaining window.** The padlock keeps that window on one project, including all linked Git worktrees. A second authorized window shows **Another window is sharing** and retries every five seconds. It can take over when the current window clears the feed or after 15 seconds without an upload, even if the first window stays open and locked.

When the desktop window moves to another project, the feed continues with that project. After ten seconds without a change the open tab keeps the last headline and marks it **WAITING**. You can still tap to read the message. On a private ChatGPT Site, reopening on any signed-in device shows the saved headline as **Last update**. The original message and topics are unavailable after the live snapshot expires.

**LIVE** means the reader is available. Standing by means no active work. **PAUSED** means the reader is unavailable. Each active task or unanswered question keeps its own plane, up to eight planes. A single agent can have two tasks in flight. During standby, a single plane cruises.

### Headlines and topics

The agent and activity stay fixed on the left and follow the same turn as Godot, even when a different chat supplied the headline. Elapsed time, tokens, thinking tokens and estimated cost scroll only when they exceed the remaining space. Thinking tokens already count toward the total. With reduced motion enabled, swipe the figures to read them.

While **Live** or **Waiting for updates**, double-tap the sky and pop the balloon within 12 seconds. **main · 2 worktrees** shows the computer’s current branch and the number of checkouts, including detached ones. The next line counts uncommitted changes in that checkout. Update Relay first, then the desktop and reload the page. Keep the computer awake and sharing. Asking for changes leaves an idle flight idle.

The browser shares the iPhone’s headline feed, even without a paired phone. With the updated desktop, relay and viewer, your messages appear in gold and uncommitted file counts in umber. When a local summary is available, the browser shows its headline and up to four topic names. With summaries off, the computer sends the visible agent update. Tap a generated headline or topic to see the filtered message as plain text (up to 300 characters). Tap again to return. Each viewer switches independently. If the computer sends no separate original, tapping shows **Original message unavailable** and leaves the flight in view. While there is no headline, the browser shows activity status. Reopening during live activity restores the current update. Brief intermediate updates between snapshots may be skipped.

The lettering uses solid WebGL meshes made from fonts available on the viewer. The headline and topics approach along the flight path and scale together to fit the screen. When several tasks fly, four pulsing dashes mark the plane that spoke the current headline for up to six seconds. A question or another label takes priority. The speaker uses the existing temporary task number.

### Audio

Tap the speaker in the bottom bar to open the audio controls. Tap it again, tap outside or press Escape to close them. Each starts off on your first visit and turns yellow when selected. The viewer remembers those switches in localStorage for this browser and site. Demo and live choices are separate. If storage is blocked, your choices last for this visit. If the browser blocks autoplay, tap **Tap to resume audio** once for all selected channels. The waveform turns green while a headline plays. Pause the flight or leave the tab to silence playback.

- **Propeller** plays Godot’s engine, wind and event sounds.
- **Music note** plays Plane’s soundtrack. The private viewer loads tracks on demand and rotates through seven sets. One active task selects Working, two or more select Airshow. The Pages demo includes a Working track and an Airshow track for formation rolls.
- **Waveform** plays new spoken headlines in the private viewer. On Windows or Mac, choose Qwen, Kokoro or CosyVoice Wu in **Settings → Voice**. Tap the waveform and wait for the next headline. The browser lowers music and effects while a line plays.

In the private live viewer, **Music**, **Voice** and **Effects** each show **Off at 0%** and **On from 1% to 100%**. Drag to zero to turn a channel off. Tap its icon to mute or restore the last positive level (100% if you have never set one). A muted channel stays at zero after reload. Turning Voice off stops speech requests. Turn it back on to hear the next new headline.

Live music fades to 50% of your Music setting after two minutes with no active tasks and to 5% after five minutes. When a task starts, music returns to normal. Each fade takes five seconds. An unanswered question alone leaves the music quiet. Speech still lowers it further. A manual airshow uses your chosen music volume until the show ends. The public demo always uses its usual volume.

The live viewer keeps MP3s in the browser’s Cache Storage as it needs them, up to about 16 MB for all 21. Each new build includes a hash of each recording. Unchanged tracks play from storage without a relay request. If the browser clears a file or the recording changes, the viewer downloads it when needed. Playback still works when storage is blocked. Music updates preserve your saved Voice choice.

While a browser listens, the computer sends the relay up to 2.5 seconds of audio at a time for the displayed headline. These chunks can contain your requests and private replies. An open voice socket renews listening permission. It expires within 12 seconds of the last renewal. The browser skips lines already in progress when it joins or reconnects.

### How the planes react

Godot uses the same event filter and stunt rules as the iPhone Plane scene. Each task has its own count of successful commands.

| Event | Reaction |
| --- | --- |
| Successful tool | Its name above the main plane, such as **read** or **command ×4**. Other planes name only commands and helpers. |
| New task or successful edit | Wing waggle |
| First successful command in a task | Barrel roll |
| Task done after a minute or more | Loop, unless it leaves a question open |
| Failed tool | Warning and crosswind |
| Task stopped | Tumble |
| Open question | ? → ?? → ??? and a pulsing ? until cleared |
| New commits | Balloon |

The wing trails show how a task stands, in the [same colors as on the computer](../docs/guide.md#what-you-see). Working trails stay at full brightness for the first half of their length, then fade toward the tips. Each plane shuffles 12 bright colors and uses one per stunt on both wings. All 12 appear before the next shuffle, with no back-to-back repeats. Helper dashes, questions and errors keep their usual colors. Stunts leave longer arcs that shorten over one second if work continues. Idle cruise clears both trails immediately. Short dashes mark a wait for a helper even at low speed. A page opened during a wait for a helper shows it at once, unless more than 32 events followed its start.

Idle flight moves at 15% of working speed. When work starts, the propeller spins faster, the view widens by 2° and four faint streaks pass the nose for 0.8 seconds. Tap **Airshow** for 1.5 times working speed, longer and wider trails, stronger wind and engine sounds, and a 5° wider view than idle. The formation accelerates over 1.5 seconds and eases back over two seconds. Airflow appears for 1.2 seconds at launch and briefly on selected descents in loops, spiral dives and hammerheads. Automatic bursts start at least eight seconds apart. Stunts keep their original timing. The sample demo uses the same effects for its formation roll.

Tap a plane for a random stunt, never the barrel roll or loop that mark a command and a finished task. Tap again while it flies to queue another. On the third in a chain, up to two nearby free planes join in. Airshow runs all 32 moves. The hosted build samples Godot’s own flight paths at 60 Hz. Shuffle order, wind direction and rendering timing are local to each viewer.

### Privacy and authorization

With the updated desktop and relay, sharing sends filtered changes even when nobody is watching. The computer sends no periodic heartbeat. While sharing, the desktop opens an authenticated WebSocket at `/api/publisher` to receive Git request IDs. Relay checks for requests about once a second even without viewers. The desktop posts the filtered reply separately to `/api/flight`. Only the requesting viewer can retrieve it, once within 12 seconds. Settings still control event messages. Counters and animation cues work as before. Stop sharing on the computer to end uploads.

Only viewers with **Voice** on request speech. Requests expire within 12 seconds of the last renewal. After a quiet spell, the computer checks for a listener when it sends the next eligible headline.

Godot publishes the project in the desktop window through its existing Codex and Claude Code reader. The same workspace and account checks apply. One relay serves every project. Godot posts snapshots directly to `/api/flight`. The browser receives the current flight and changes over `/api/stream`. Both the web viewer and iPhone reconnect the WebSocket after an interruption. A network that blocks WebSockets prevents live updates. With Voice on, each viewer receives audio and the matching headline in one binary WebSocket message. Each device skips overlapping samples when the connection renews. A new listener waits for the next headline. Update the relay before updating the viewers.

- **Shared content.** A snapshot can include the active agent, elapsed time, usage and estimated cost, pending questions, commit counts, current headline, filtered agent message and topic names. Headlines include uncommitted file counts and, depending on the desktop **Your messages** setting, the filtered start of your request (**On**) or a model acknowledgment (**Echo**). Choose **Off** to hide both. A listening browser or iPhone can receive audio for these headlines and agent replies. On request, the relay also handles a shortened branch label, worktree count and uncommitted change totals. The response is separate from the activity stream. Treat the relay and its backups as private.
- **Identifiers.** Original chat IDs, account IDs and project paths stay on the computer. The feed uses a random run ID, a sequence number and up to eight temporary task numbers. Typed messages, tool arguments and topic evidence are excluded as separate fields. Displayed text can still disclose project details.
- **Continuity.** The relay keeps one current snapshot per publisher with up to 32 recent animation cues each. Reconnecting starts at the current flight. Older actions can be missed. After ten seconds the API returns only a run and sequence with an empty snapshot. On Sites, the first idle read discards activity, audio, topics and the original message. The Site keeps the latest generated headline alongside the run, sequence, project identifier, any pending Git exchange and listening lease until a new snapshot replaces it or the computer clears sharing. A title without topics or a separate original could be an unsummarized reply, so it is discarded too. The Node relay keeps no idle headline. A different publisher can take over after 15 seconds.

### Private Sites deployment

To watch live in a browser, connect your Windows PC or Mac to a private ChatGPT Site. You can skip iPhone pairing. Keep the computer awake and PeekPal open.

1. Open **Settings** on your computer. On Windows use a build with Relay support. If it’s missing, close the window and [run PeekPal again](../docs/guide.md#from-a-terminal).
2. On your computer, send this request to Codex. It follows the [Sites setup guide](relay/SITES.md).

   > Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this computer automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

3. Wait for **Sites live** in **Settings → Relay**. Open the link Codex gives you in a WebGL 2 browser and sign in with the ChatGPT account that owns the Site.

The browser starts muted. Tap the speaker for [audio options](#audio). To open the live feed from your desktop or home screen, [install Plane](#install-plane) from the private link.

To pause sharing, choose **Settings → Relay → Stop** on your computer. Sharing stays off until you click **Start**. See [Desktop controls](#approve-the-computer-once) to remove saved access.

The publishing key stays on your computer. If you also use the native iPhone app, [connect it once over Wi-Fi](../docs/iphone.md#watch-away-from-wi-fi) after setup. The phone receives a token that can read the entire Site. Use a dedicated Site and rotate the token if the phone is lost.

## Development

The [viewer](viewer/src/) and [relay](relay/src/) each have their own package, lockfile and tests. Edit the HTML template in `viewer/src/page.html` and the rendering entry point in `viewer/src/flight.js`. The browser and server use the same packet validation in `relay/src/schema.mjs`. [Technical notes for self-hosting](relay/README.md) cover the Node CLI, SQLite, owner approval and browser pairing. Only authenticated requests can retrieve the live page through the relay. Keep its `public/` directory behind the relay.

From the repository root, run `npm ci --prefix web/viewer` once. Choose a build below. The Pages demo uses the checked-in assets.

| Build | Command | Generated file |
| --- | --- | --- |
| Public demo | `npm run build:pages` | `web/dist/pages/` including HTML, icons, manifest and worker |
| Private viewer | `npm --prefix web/viewer run build:live` | `web/relay/public/plane.html` |

For the complete suite use Node 22.13 or newer, Godot 4.8 and FFmpeg on macOS. Run `npm ci --prefix web/viewer`, `npm ci --prefix web/relay`, `npm --prefix web/viewer run build:live` and `npm run test:web`. Only the live build needs Godot and FFmpeg. The live build also refreshes `web/viewer/cues.json` and the 21 MP3s in `web/relay/public/music/` from the Godot project. Commit these assets with the live HTML and manifest. Both builds use the PNGs in `web/relay/public/` exported from `web/viewer/src/peekpal-icon.png` at 180, 192 and 512 pixels. Keep all of these files together so the Pages build and relay hosts can run without the capture tools.
