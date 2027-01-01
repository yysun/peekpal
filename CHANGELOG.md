# Changelog

## Unreleased

- Receive both computers’ headlines and speech over one shared private Site on iPhone. **Relay · 2** shows when both are sending updates. Update the Site and its database first, then the iPhone app.

- Choose **Automatic** on iPhone to receive headlines and speech from two paired computers on Wi-Fi, including during background playback. Check both connections in Settings or look for **Wi-Fi · 2**.
- Turn on **Settings → Connection → Relay only** on iPhone to stay on Relay even when direct Wi-Fi is available. PeekPal remembers the choice for each paired computer across restarts.

- Choose **CosyVoice Wu** (CosyVoice2-Wu-SFT) in desktop Voice settings to hear Chinese headlines in Mandarin or Shanghainese (上海话). When you select Shanghainese, PeekPal also asks the headline model to write Chinese headlines and Echo in Shanghai dialect.

- Double-tap the sky to check Git changes on iPhone or the web even when Relay is waiting for updates. On iPhone the same gesture silently restores the last available summary, even after reopening a private Site connection. The iPhone badge now shows **Wi-Fi**, **Relay**, **Reconnecting…**, **No network** or **Disconnected**. When the phone has no network, PeekPal suggests checking Airplane Mode in the app and on the Lock Screen during background playback. Update Relay before the desktop and viewers.

- iPhone Settings groups controls under **Sound**, **Computer** and **Connection**. Check the connection type and source computer above **Disconnect**. Update each paired desktop to identify the source when two computers share a private Site.

- On iPhone, **Previous** and **Next** on the Lock Screen or in Control Center fade music back to your chosen volume and restart the idle timer.

- PeekPal skips asset importing on desktop startup. Open windows keep working when npm clears its cache.

- Desktop startup progress appears in the terminal during Godot setup and graphics loading. Ollama and Qwen can finish starting while you use the viewer.

- Plane’s HUD now shows PT (PeekPal speed) instead of knots. Normal working speed reads 620 PT. Flight speeds are unchanged.

- The desktop header briefly shows “Codex is compacting context” or “Claude is compacting context” when the chat log reports that compaction finished.

- Unlocked desktop windows show active chats across projects. When more than one project is active, repository names appear beneath the planes between events. Gold identifies the repository behind the current headline. Desktop headlines show the repository name. Voice skips the repository label on chat updates. Lock the window to see only the selected project and its linked worktrees.

- PeekPal now shares a verified Godot 4.8 installation with GitPal through GodotPal. The launcher requires Node.js 22 or later.

- Pair an iPhone directly with Windows or Mac. The updated iPhone app lists nearby computers, remembers local nicknames and lets you pause a search. Automatic tries the last computer first, then other saved computers nearby. Without Wi-Fi it goes straight to the selected computer’s configured Relay. Building the phone app still requires Xcode on a Mac.
- Windows can now publish to a private Site or self-hosted Relay. An updated Site can accept separate Mac and Windows keys for one shared live feed.

- Windows now supports optional Kokoro speech. With Python 3.12.4 or later, Windows viewers share one local model per engine across windows and project switches. On both desktops, spoken headlines wait for their turn across windows and a stuck voice server can restart.
- PeekPal preloads the selected local Ollama model. Echo allows time for loading after idle and recognizes Chinese questions and observations across greeting punctuation.

- **Your messages → Echo** replaces Cue. All four desktop views show a gold headline and can read it aloud before the next agent reply. **On** uses the filtered start of your message. **Echo** uses the selected model and headline language to acknowledge it. Paired iPhones and Relay viewers receive the headline and can hear it with Qwen or Kokoro. Saved Cue preferences become **Off**. Update iPhone, web and Relay for matching colors.
- **On** and **Echo** accept short replies in any language. Stop commands stay silent and likely PINs and verification codes are filtered.
- Quick follow-ups and agent headlines play in order, including repeated lines. Each headline stays on screen through playback, with a short pause before the next line.

- After a successful turn, PeekPal checks the worktree once. Uncommitted file counts appear and can be read aloud on desktop, iPhone and web. Plane adds the branch or worktree label locally. Repeat reminders pause for 15 minutes per worktree. A clean check or a change to the checked-out commit resets the wait.

- Reopen your private PeekPal Site on another device to see the last generated headline while the Mac is quiet. The saved headline is replaced on the next update and cleared when you stop sharing.

- On iPhone, PeekPal automatically switches to voice only when another app plays audio, including while the phone is locked. Set **Music** to zero to keep it off when the other app stops.

- On iPhone, use **Previous** and **Next** on the Lock Screen or in Control Center to switch music genres while spoken headlines continue. The same player keeps the track running as you leave and reopen PeekPal.

- In Plane, tap a generated headline or topic to see the filtered agent message, then tap again to return. This works on desktop (Live and Replay), iPhone and the live web viewer. Updated iPhone and relay builds receive up to 300 characters of the original update alongside each live summary.

- All four desktop views show open questions alongside ongoing work. The latest interruption, early stop or usage limit stays visible for 90 seconds even if another chat finishes successfully.

- In Plane, double-click the sky and pop the changes balloon to see the current branch and worktree count above uncommitted changes. An updated iPhone or live web viewer can request the same details, including the branch name. Relay needs an update too.

- PeekPal remembers which windows you minimized when you quit. Windows for separate session homes keep their own state even in the same folder.

- Live chats [cycle through the available voices](docs/guide.md#spoken-headlines) in English and Mandarin before repeating, then reuse idle voices first. Live headlines no longer show or say session numbers.

- Replay now uses the selected local model and headline language. It summarizes filtered agent updates as you reach them and leaves the saved live story unchanged. Choose **Agent messages** for the original wording.

- All local models now use the same headline prompt to preserve timing and conditions in English and Chinese.

- Windows Qwen TTS now prefers [1.7B on NVIDIA CUDA](docs/guide.md#windows-qwen) when installed. The 0.6B installation stays available. On Windows and Mac, Qwen and Kokoro start sooner when speech generation settles into a steady pace and buffer more when it slows down. Relay uses the same timing.

- Windows Qwen TTS can now run on the CPU with [OpenVINO](docs/guide.md#windows-qwen). It falls back to CUDA if CPU synthesis fails.

- PeekPal now always uses `~/.peekpal` for the current OS user. It no longer reads `PEEKPAL_HOME`. Files in a custom folder stay there. If you paired an iPhone using that folder, pair it again.

## 6.0.0 - 2026-12-29

### Before upgrading Relay

**Sharing now sends filtered activity to your private relay even when nobody is watching.** This can include agent replies. If you relied on uploads pausing when the last viewer left, choose **Settings → Relay → Stop** on the Mac before updating either side. Closing the browser leaves sharing on.

**To share one project, close other PeekPal windows and lock the one you want.** The padlock covers that window and all linked worktrees. After 15 seconds without an update, another authorized window can take over the relay even while the locked window stays open.

**Update your private ChatGPT Site or restart your self-hosted Node relay with the new build first.** Then update the Mac, reload the web viewer and rebuild the iPhone app if you use it. Updated viewers require WebSockets for all Relay activity, even with Voice off. Networks that block WebSockets prevent live viewing over Relay. Direct iPhone connections over Wi-Fi still work.

### Live viewing and sound

- The Mac stops periodic uploads. After ten seconds without a change, **Waiting for updates** replaces the last headline. Viewers keep listening and music continues. A quiet Mac and a disconnected one look the same until the next update.
- Activity and spoken headlines travel over one secure WebSocket per viewer. Speech streams directly without separate downloads. Listeners skip missed lines when they reconnect.
- The private web viewer remembers separate **Music**, **Voice** and **Effects** levels for each site in your browser. Drag to 0% to mute or raise the slider to turn sound on. Tap the icon to restore the previous level. Muting **Voice** stops speech requests.
- In all four Mac views and the private web viewer, music fades to 50% of your chosen level after two minutes without active tasks and to 5% after five. Each fade takes five seconds, including the return to normal when work resumes. Manual airshows use your usual volume.

### iPhone companion

The iPhone app ships separately. Rebuild it in Xcode for these changes.

- The same idle music fades work while the phone is locked. Voice and effects keep their own levels. Spoken headlines use the same Relay connection as activity, including during background playback.
- Incoming calls pause playback. When iOS allows it, the same track resumes and the phone reconnects for new headlines. **Stop** or disconnecting headphones cancels automatic resumption.

## 5.3.0 - 2026-12-29

### Headlines

- In **Settings → Headlines**, choose a local OpenAI-compatible server. Ollama remains the default. For Magnitude, change the port to `10100`. PeekPal remembers the URL and model together and keeps the optional API key only until the window closes. The server controls context size.
- Spoken summaries use a more conversational tone. The Nemotron 3.5 Bolt E4B prompt asks the model to preserve plans, timing and conditions, and includes technical translation examples for Chinese.

### Plane

- Across desktop, web and iPhone, mountains are 25% lower while snow and vegetation keep their coverage. Country names appear in light gold.
- A quarter of the low clouds drift near cruise altitude, at 1,300–2,100 ft on desktop and 2,400–3,200 ft on iPhone. Clouds have softer shading and fade around headlines and topic names. Lower light catches the planes and glints on the dark blue cockpit glass.

### iPhone companion

Rebuild the app in Xcode to get these changes. The desktop update does not install it.

- **Background playback is on by default**, including after an upgrade. With a live connection and **Music** above zero, music and spoken headlines continue when you switch apps or lock your phone. Private headlines can appear on the Lock Screen even with **Voice** muted. Tap the sky and use the lock beside the gear to turn background playback off. **Stop** ends only the current session.
- When a connection drops, the Lock Screen shows **Reconnecting…**. Local music continues for up to five minutes while the phone retries and can switch to your authorized Relay. Voice resumes with new headlines. **Stop** cancels retries.
- Choose Kokoro or Qwen on the Mac to stream live speech over a compatible private relay. This can use mobile data while locked. Set **Voice** to zero to stop speech requests. If you host your own Node relay, update and restart it.
- Swipe left or right to roll, up to loop nose-down or down to loop nose-up. Keep steering through one stunt per swipe.
- The plane cruises around 3,000 ft. The camera looks 8° farther down, and you can fly from about 800 to 5,000 ft. Terrain checks now cover both wings as well as the fuselage.

### Relay

- Updated Mac and Relay builds pause activity uploads while nobody is watching. A small heartbeat continues every five seconds. Opening a remote viewer wakes live updates even when muted. Update both sides for this behavior.

### Quick start

Quick Start now shows both commands. Use `npx "github:yysun/peekpal#semver:*"` for the latest release or `npx "github:yysun/peekpal"` to try unreleased changes from `main`.

### Removed

The standalone `PeekPal.html` demo and its build command, `npm --prefix web/viewer run build`, have been retired. Open the [Pages demo](https://yysun.github.io/peekpal/) online first. It can reopen offline only while the browser keeps its cached copy. To host the demo yourself, run `npm ci --prefix web/viewer` and `npm run build:pages`, then serve `web/dist/pages/` over HTTPS.

## 5.2.0 - 2026-12-28

**Check what you share after upgrading.** A window now shows working chats from the main checkout and every linked Git worktree together. The padlock keeps other projects out, but messages from any linked worktree can still appear on your screen, paired iPhone or connected browser. Stop sharing before opening sensitive chats.

Update your private relay and reload the browser viewer for the new status messages, flight effects and music. The iPhone app ships separately. Rebuild it in Xcode for the phone changes below.

### Added

- **Three new music sets.** Bossa Nova, Impressionist and Lo-Fi Hip-Hop bring the total to seven. Each has an Idle, Working and Airshow track. Click the genre or track beside **LIVE** on desktop, or tap it on iPhone, to skip to the next shuffled set without changing the activity.
- **Clouds react to each plane** on desktop and iPhone. A wingtip leaves a curl of vapor. Flying through a cloud rocks the wings and opens a gap that closes behind the plane. Follow a plane through dense cloud to see mist and sunlight and hear the propeller soften.
- **Portrait flight on iPhone.** Tilt steering follows the screen in portrait and either landscape orientation. Tokens and cost appear only in landscape. The phone vibrates for headlines, questions, turn endings, tilt calibration, cloud entry and reaching the flight ceiling.

### Changed

#### Projects, headlines and voice

- Each working chat gets its own plane, up to eight at once. Headlines, topics, usage and replay cover linked worktrees. An unlocked window still follows new turns into other projects. Activity from two Codex accounts within a day across the worktrees pauses Codex for the repository. Claude Code continues.
- Both agents show “working with a helper” while waiting. Each finished Codex helper counts as a completed tool. Claude Code stays active until its last helper reports and Claude answers. The status distinguishes “waiting for you” and “hit its usage limit”.
- Ollama headlines describe what the agent did in full sentences. Ollama keeps the model loaded for 10 minutes after a headline. With Qwen selected and **Play on this Mac** on, the voice model loads at launch and stays loaded across project switches.
- On the Mac, a spoken headline stays until it finishes. Every queued headline appears, but only the newest is read aloud. Questions take priority and are always read. Before switching projects, PeekPal gives pending headlines up to 30 seconds to appear.
- Minimizing the desktop window stops drawing to free GPU capacity. Headlines, voice and sharing continue.
- Four tracks have a softer mix, Retro Synth changes activity without a volume swell, and message sounds stay clearer during speech on desktop and iPhone.

#### Plane

- **Wing trails show turn status** on desktop, iPhone and the web. A bright solid trail in the plane’s color means work, dashes mean a helper, yellow means an open question and red marks an error or usage limit for five seconds. Idle cruise clears the trails. Stunts trace longer arcs in 12 shuffled colors, with matching wings. Helper dashes, questions and errors take priority.
- The plane you follow names every successful tool, such as “read” or “command ×4”. Other planes name only commands and helpers. Turning off **Event messages** hides the labels and keeps planes with open questions in view.
- A loop marks the end of a turn lasting at least a minute, unless a question stays open. The plane stays in view through the loop. Taps and **Space** draw from 30 stunts, leaving the barrel roll and loop for events. Airshows still use all 32.
- On desktop and iPhone, planes stay in free flight after 30 quiet seconds. Zoom out to see the whole Earth. Press **H** or tap the house to fly home. Both apps share a new launch picture that fits either phone orientation.
- On all three viewers, idle cruise is quieter. Work and selected stunt descents bring brief wind streaks. Airshows reach 1.5 times working speed with a wider view, broader trails and louder engine and wind. Fast stunt descents also bring screen-edge streaks on desktop and iPhone.
- The map uses cream country names and gives large cities priority. City labels fade in and out with their dots. The browser viewer adds terrain labels, cloud and aircraft shadows, reflections on the sea and highlights on banking planes.
- The browser and iPhone target 60 FPS during activity and 30 FPS after 30 quiet seconds. Desktop stays at 30 FPS.

#### iPhone controls

- Carry dive speed into higher climbs. Fast dives bring screen-edge streaks, fast turns widen and climbs need less tilt. The nose stays up in a held climb. Tilt and drag use the same flight controls.
- Set the phone face up for two seconds to pause tilt. Hold it steady for about half a second after pickup, launch or rotation to recenter. The small wings turn from amber to mint when ready. Tap the sky to recenter immediately.
- **Fly home** ignores tilt and circles the city for 30 seconds. Use the button or drag sideways to cancel. Stunts and airshows still work en route. If the relay is unreachable, the footer shows the trip or tells you to pick a city on the Mac.

### Fixed

- Very large Codex logs load in seconds instead of minutes.
- Old token and cost figures clear when a question outlasts its turn or the feed disconnects.
- The browser viewer restores activity after missing events in the background and keeps a red plane visible when a new task starts and space allows.
- Qwen limits each spoken line based on text length so a missed ending can’t keep it talking for minutes. Kokoro reads numbers and unfamiliar words instead of dropping them, including numbers in Chinese headlines.
- The iPhone reaches the relay sooner after leaving Wi-Fi, keeps its private Site key through a Mac viewer restart and reports specific connection errors instead of “Relay unavailable”.

## 5.1.0 - 2026-12-27

### Added

- **Set up PeekPal with one request.** Ask Codex or Claude Code to [use the PeekPal skill from GitHub](README.md#quick-start). It checks your computer, opens the viewer, then offers local summaries and voice. It asks before downloading Ollama, Qwen or a model. There is no skill to install.

### Changed

- **One iPhone pairing and one relay for the whole Mac.** Your phone and browser now show whichever project the desktop window shows. Before, they disconnected whenever it left the folder you paired in. **If you paired for one project only, every project the window follows can now appear on them.** Click the padlock to keep others out.
  - You don't need to pair or connect again. PeekPal uses the pairing and the relay saved last on this Mac. **Stop** and **Forget** now apply to the whole Mac, and **Forget** removes what older folders saved.
  - Close PeekPal windows that are still open from an older version. They can keep sharing on their own.
  - If your iPhone watches through a self-hosted Node relay, connect it to the Mac over Wi-Fi once.
- **One headline source for the whole Mac.** The model, or **Agent messages**, that you picked last now applies to every project, so a new worktree no longer goes back to **Agent messages**. A project you left on **Agent messages** can start using your local model.
- **The view you picked last now opens in every project.** No setting is saved per project any more.
- **Linked worktrees show the repository name** on the Mac and iPhone, instead of a folder name such as `wonderful-bhaskara-306381`. Hover over the padlock to see the folder.

### Fixed

- The padlock now holds the whole Git repository. If you locked the window in a linked worktree that was later deleted, it stayed there and ignored new turns in the main folder.
- Connecting a relay no longer fails now and then with **Could not contact the relay directly** when the relay is fine. **Stop** also tries again if it cannot connect, so the last update does not stay on the relay for a few more seconds.
- A second desktop window now shows **Another window is sharing** when the relay already has a live publisher. It keeps retrying every five seconds.
- The iPhone now shows **Relay · Mac offline** when the relay responds without a current feed. Connection errors, denied access and invalid replies still show **Relay unavailable**. Self-hosted Node relays need the server update to report expired feeds.

## 5.0.0 - 2026-12-27

### Added

- **[Install Plane on desktop and phone](web/README.md#install-plane).** PeekPal Demo gets new flights from GitHub Pages after stable releases and can reopen the last saved sample offline. PeekPal Live opens your private relay and picks up its deployed viewer on the next fresh launch. It keeps music it has already played and downloads a track again only when it changes. The desktop, iPhone and web apps share the orange plane icon.
- **Live activity in the browser.** The agent and activity stay fixed on the left and follow the same turn as Godot. Elapsed time, token counts and estimated cost scroll when space runs out.
- **Audio and 3D headlines in the browser.** Open the speaker in the bottom bar. In the private viewer, tap the waveform for new Kokoro or Qwen headlines from the Mac, the note for Plane’s adaptive soundtrack and the propeller for engine and stunt sounds. The browser remembers each choice. One tap resumes saved audio if the browser blocks autoplay. Headlines and topics fly toward the planes and pass overhead when replaced. The offline and Pages demos include effects and two tracks.
- **Private remote viewing.** [Ask Codex](web/relay/SITES.md) to set up a private Site and connect this Mac workspace automatically. Keychain restores access on launch. **Stop** pauses sharing until **Start**. **Advanced → Forget** removes access and lets you enter another address.
- **Watch on iPhone.** Paired iPhones automatically switch to your private Site in the app and return to direct Wi-Fi when available.
- **Public Plane demo and private relay.** Choose **Watch live** to open your own Site and sign in. The demo remembers the last HTTPS address on this device.

### Changed

- **Choose the headline source in Settings.** Under Headlines, select **Agent messages** or an installed local Ollama chat model. The dropdown and the menu beside the view picker share one choice per project.
- **Each viewer controls its own audio.** Sound and Voice each start with **Play on this Mac**. Turning it off dims the local volume controls. The project speech switch, iPhone switches and **M** and **V** shortcuts are gone. **Voice on the Mac starts off after this update, even if you used it before.** To hear headlines, turn on **Settings → Voice → Play on this Mac**. PeekPal generates speech on demand. A paired iPhone on Wi-Fi or a browser on the relay can request Kokoro or Qwen even when this Mac is muted. The Mac no longer sends playback settings to the iPhone. Rebuild the iPhone app for voice requests, home city updates and Git change counts. **Voice on the iPhone starts at 40%** unless you’ve saved a level there.

### Fixed

- **The iPhone shows who worked last.** Open the app or reconnect over Wi-Fi, and running tasks appear at once. If the other agent worked while you were away, its plane flies in and takes the lead. Update the iPhone app to see this.
- The macOS Dock icon now has rounded corners and matches the size of neighboring icons.

## 4.2.0 - 2026-12-27

### Added

- **Follow projects in one window.** PeekPal follows the latest turn you start in Codex Desktop or Claude Code. Before sharing your screen, click the bottom-left padlock to keep other projects out. Linked Git worktrees still count as the same project. Click again to resume switching.
- **See which agent needs an answer.** A gold **?** pulses above the plane when an agent opens a question form. Answer the form or send a message in the same chat to clear it.
- **See your plane’s coordinates.** Press **I** in Plane to see latitude and longitude below the compass.

### Changed

- **The project name stays visible** beside the current activity. Hover over the padlock for the full path. Running PeekPal again from the original folder brings an unlocked window back to it.
- **The Mac pairing dialog explains what the phone receives.** Updated iPhones show the paired folder’s name. Sharing stays with that exact folder, even across linked worktrees.

### Fixed

- **Faster iPhone reconnection.** When the viewer restarts or returns to the paired folder, the Mac accepts the phone while it reads session history. The iPhone companion is updated separately.

## 4.1.0 - 2026-12-27

### Added

- **Ambient joins the music rotation.** Open Sky, Sunward and Updraft play as activity picks up. Each window shuffles all four sets once, then repeats that order.
- **See which plane said the headline.** When several planes work in Plane, short dashes flash above the one that spoke, as if it talks, for six seconds after its headline appears. Replays and the iPhone show them too.
- **Flight instruments in Plane.** Press **I** on desktop to show or hide the green head-up display. On iPhone, tap the sky and then the horizon button. Tap the sky again to hide it. The display tracks speed, altitude, heading, pitch and roll through stunts. On a Mac with an HDR screen its green lines are brighter than white.
- **Sun glints in Plane.** The sun catches the wings as the planes bank, and small sparkles flash on the water. This works on any screen.
- **Choose the plane to follow.** Click another working plane in live Plane, or tap it on iPhone. It becomes the lead, does a solo stunt and keeps the camera while it works.

### Changed

- When a tool fails in Plane, three exclamation marks appear one at a time above the plane. You hear a gust of wind as the plane dips, banks and steers back on course.
- The arch stunt now follows a slightly narrower path to keep the wingtips in view on square screens.
- **Two or more active turns play Airshow music** in every live view and on iPhone. The sets keep rotating. Starting a show with **Q** or the three planes holds the current Airshow track until the show ends.
- **The airshow on desktop and iPhone** shows each stunt’s name in gold above the lead plane. The formation flies level for 1.5 seconds between moves while the music continues.
- PeekPal opens with a centered Plane scene on desktop and iPhone. The sample messages disappear when your view loads.
- **Releases now come from version tags.** Run `npx "github:yysun/peekpal#semver:*"` to get the newest release. The old command, `npx github:yysun/peekpal`, still works but now runs the development version from `main`.
- When a message arrives in Plane, the light that crosses the headline is now a slanted white glint with a gold edge.
- In Plane, clouds fade out as you zoom away, so nothing covers the globe from space.
- **Ollama headlines prioritize the latest agent update.** PeekPal keeps the previous story for topic matching. It no longer reads the project README for summaries or generates a project description. Existing headlines and topics still load.
- **Living Type** shows larger amber follow-ups across up to three lines. With **No Ollama**, longer messages wrap into the space above the activity row.
- **Headline and voice settings are regrouped.** **Read aloud** (before, **Read headlines**) is now on the Headlines page, next to the language and the name of the model that writes the headlines. The Voice page has only how it sounds, and its **Voice** row is now called **Engine**. Your saved settings stay as they are.
- Pressing **V** briefly shows whether headlines are now read aloud.
- The headline language is greyed out with **No Ollama**, where it has no effect.

### iPhone companion

The phone app is a separate Xcode build. Updating the desktop viewer leaves the installed phone app unchanged.

- **Fly offline.** Open the app to fly and hear music before pairing with a Mac. Use two fingers to look around or pinch to zoom.
- **Tilt to fly on iPhone.** Hold the phone steady for about a second, then tilt to steer without touching the screen. Small wings at the top bank with the phone. Tap the sky to recenter. Dragging still works and takes priority over tilt.
- **Airshow on iPhone.** Tap the sky, then the three planes to start all 32 stunts. Tap the gold square to stop after the current move. It works offline too.
- **Climb and dive on iPhone.** Drag up or tilt forward to dive and speed up, with wind rushing past and a louder engine. Drag down or tilt back to climb and slow down.
- **Settings on iPhone.** Tap the screen, then the gear, to set the music, sound effects and voice of the phone apart from the Mac. A sound you do not touch still follows the Mac. **Disconnect**, **Reconnect** and **Forget Mac** are there too. The phone still connects by itself, unless you disconnect it.
- **Icon buttons on iPhone.** Tap the sky to show flight instruments, Airshow, Fly home and settings controls. Tap again to hide them all, instruments included. The instruments button replaces **Photo**.
- **Steering on iPhone responds faster.** The planes bank more, and turning back works at once. Dragging hides the buttons. Tilt steering leaves them available.

## 4.0.0 - 2026-12-26

### Breaking changes

- Removed the PeekPal agent skill. Replace `$peekpal` and `/peekpal` with `npx github:yysun/peekpal` in the workspace you want to watch. You can ask your agent to run the same command. Settings, saved stories and iPhone pairings keep their existing paths.
- Retired the iPhone trial’s Mac launch scripts. Start the Mac viewer with the same `npx` command. [Reuse a trial pairing](docs/iphone.md#what-the-code-protects) by pointing `PEEKPAL_HOME` at the trial preferences folder.

### Added

- **A Victory Roll on the way home.** In Plane, press **H** or tap **Fly home** on iPhone. The formation rolls together with gold trails and eases into the turn. The camera turns toward home at once and keeps it in the middle of the screen. On arrival the city glows under fireworks and a soft chime.
- **Chain solo stunts.** Click or tap a plane again during its stunt to add a move. Pink and violet trails mark longer combos, the whistle rises with each move, and at **×3** the two nearest free planes copy the finish. On desktop, the stunt’s name now appears above the plane, as on iPhone.
- **Photo mode.** Press **P** in live Plane or tap **Photo** on iPhone to hide the controls and activity labels while the headlines and map stay visible.
- **A balloon with your current changes, on desktop.** Double-click the sky in live Plane, then click the balloon to see how many files and lines are not committed yet.
- Click a commit balloon in live Plane, or tap it on iPhone, to pop it with confetti and a short sound.
- Plane names the country under the lead plane, such as **Over Canada**, on desktop and iPhone. The lookup works offline.

### Changed

- **Final answers are now headlines too**, for Claude Code and Codex. They show on screen, in replay and on a paired iPhone, and are read aloud when speech is on. Only progress messages did before. Text that looks like a credential is still held back.
- Quick replies Claude gives to messages you send while it works now become headlines. They show once Claude Code logs them, when its next step starts.
- Each plane keeps its color. When work switches agents, the next plane flies into view and the camera follows it as the previous lead peels away.
- The planes head home after 30 quiet seconds, down from 90.
- The live status bar is shorter on desktop and iPhone: a **LIVE** badge, then the music genre and track, such as **♪ Jazz · Night Express**. It no longer counts sessions. The orchestral tracks are now called Reverie, Momentum and Crescendo.
- In Plane on desktop, a double-click no longer resets the camera up close. Press **R** to bring it back.
- On iPhone, the button that ends a flight home now says **Fly freely**.
- Clouds are fluffier, and low clouds gather over water.

### Fixed

- After you look around the idle globe, the camera returns to the planes when new work starts.
- The hint to choose a home city clears after five seconds, or as soon as a city is found.

## 3.2.0 - 2026-12-26

### Added

- Plane shows city names and bright white dots. An amber ring and house mark home. During Fly home, other city names dim while the dots stay bright.
- Retro Synth adds Moonrise, Orbit and Supernova. Jazz Funk gets its own airshow track, Fly By.

### Changed

- Choose a city in Settings → Home. Plane uses that city for the map, idle flight and Fly home. Existing city choices carry over. Automatic and Time zone now use the main city of your system’s time zone. PeekPal no longer requests device location on macOS or Windows.
- Window Seat, Green Lights and Jazz Airshow have left the rotation. The soundtrack now has nine tracks across Orchestral, Jazz Funk and Retro Synth. Each set is equally likely to start, and both others play before it repeats.
- Jazz Funk keeps the original Side Street, adds a quiet keyboard reply to Night Express and leaves more space before the final horn phrase in Fly By.
- Orchestral now builds from a softer Idle through triplet strings in Working to sixteenth notes in Airshow. Retro Synth follows the same theme.

### Fixed

- Ollama headlines now appear when a Claude Code session starts with a slash command.

## 3.1.0 - 2026-12-25

### Added

- **Pick the language of Ollama's headlines**, on the new Headlines page in settings: Automatic, English or Chinese. Automatic follows your messages, as before.
- Plane shows which of Ollama's topics just changed: light crosses them, a new one has a larger star, and the others are dimmer.
- Tap or click a plane for a cartoon slide whistle as its stunt starts. **Space** plays one whistle for the whole formation.
- In Plane on desktop and iPhone, a sparkling chime marks a commit, a quick rising flourish plays when you start flying home, and a rising double pop signals your message. They follow the **Sound effects** volume.
- The iPhone shows the name of the music track it is playing, next to the connection status.
- **Fly home on the iPhone.** Tap the screen for the button, next to **Reconnect**. The planes fly to the city you picked on the Mac, or to the main city of the Mac's time zone.
- **A balloon with your current changes, on the iPhone.** Tap the sky twice for the balloon, then tap it to see how many files and lines are not committed yet. With **Tool labels** on, it also names the last file an agent edited.
- Tap a plane on the iPhone and the name of its stunt floats above it, such as "figure eight!".

### Changed

- Plane has a quieter engine and wind so the music comes through during long flights.

### Fixed

- The first plane starts in the color of the agent that worked last: orange for Claude Code, blue for Codex. It was always blue before. While nobody works, it takes the color of the agent whose headline shows.
- Ollama's topics no longer fill up with several names for the same goal. A topic that continues changes in its place, and a new one replaces the topic that has not changed for longest, so Living Type rewrites less.
- Many longer progress messages from Claude Code never became headlines, because it stores them among its thinking. They now show in all views and replay, and reach Ollama. Claude's private reasoning still stays out.
- Tapping a plane on the iPhone for a solo stunt now works when your finger moves a little.
- After flying home, the planes circle your city once and fly on by themselves. They circled until you pressed **H** again before.
- Flying home now feels like a trip, also when no agent works: the engine and music of working flight, and a wide, leaning circle around your city. It slowed to idle speed near the city before.
- The iPhone shows the estimated cost of a turn. It always said "cost unavailable" before.

## 3.0.0 - 2026-12-25

PeekPal now has sound, spoken headlines, a settings screen and an iPhone companion you build yourself.

### Added

- **Music in every live view.** It follows what your agents do and keeps playing when you switch views. Each window starts with a random orchestral or jazz score. Plane also has engine and wind sounds. Sound is on at first: press **M** to mute, **−** and **+** for the volume. Replay has no music.
- **Spoken headlines.** Press **V** to have new headlines read aloud in English or Mandarin. This is off at first. The computer's own voice needs no setup. On macOS you can [install Kokoro or Qwen](docs/guide.md#spoken-headlines) for more natural voices that run locally, and choose a voice for each language.
- **A settings screen.** Press **Escape** or click the gear. Pick your home, set the volumes and the voice, and see the keys that work in each view. Settings last across windows and projects, except **Read headlines**, which is set for each project.
- **Choose which messages show**, under Messages in settings: your messages (On, Cue or Off), tool labels, and event messages such as "edit" or "command failed". Changes apply at once.
- **32 plane stunts.** In live Plane, click a plane for a solo stunt, press **Space** for the whole formation, or press **Q** to fly all 32 as an airshow.
- **Fly home.** In live Plane, press **H** to fly to your city and circle it. Press **H** again to move on.
- **Pair an iPhone** from the Mac viewer to watch live Plane on the phone over trusted Wi-Fi, with the same headlines, sound and Kokoro or Qwen voice. Sharing is off until you pair. There is no App Store app: you [build and sign it yourself](docs/iphone.md#developer-setup) with Xcode.
- From a checkout, `npm run demo` plays a 20-second demo, `npm run test:e2e` checks all four views and `npm run record:stunts` records the stunts.

### Changed

- Voyage shows the start of your messages by default, as Plane does. Choose **Cue** for only "go!".
- Without a location, idle flight uses the main city of your time zone.
- Plane's coasts and mountains are smoother.

### Removed

- `npm run show:godot`. Use `npm run demo`.

## 2.1.0 - 2026-12-24

### Changed

- All four views show live headlines in order, including repeats. Each view keeps its own animation. Switching views keeps your place, and live updates wait during replay.
- Ollama generates a headline for each agent progress message and final answer. Your messages provide context and guide the language. Only meaningful changes update the four topics.
- PeekPal restores the last saved story before contacting Ollama, even when the model is offline.
- Plane shows up to two lines of your message by default and keeps the current headline visible until the next update. The four topic dots now line up vertically with left-aligned labels.
- When location is available, the idle plane flies over your city.
- `npm run dev:godot` accepts `--project` and defaults to the caller’s directory.

## 2.0.0 - 2026-12-24

PeekPal is now one app. Open it from a terminal with `npx`, or from your agent with the skill. The separate server is gone.

### Added

- **Open PeekPal from a terminal** with `npx github:yysun/peekpal` in your project folder. Add a view name or `--ollama`. It needs Git and Node.js 18 or later, and opens the same window as the skill.
- **In Living Type each message you send is the headline**, in gold, until the next one. A long one is cut to two lines. Voyage shows "go!", as Plane and Kart do. Both also react to messages sent while Claude Code works. Launch with `PEEKPAL_SHOW_MESSAGES=0` to hide them.
- Launch with `PEEKPAL_SHOW_MESSAGES=1` to show your messages in Plane and Voyage as well, and what each tool does, such as "Fix the leftover name", with file names, searches and the start of Codex commands. Plane and Voyage have them above and below the plane or ship, in solid letters that bank with the wings, and turn and scale as you look around. Living Type has the tool below its headline. Kart has neither.
- Living Type animates what is new from top to bottom. The topics stay while your message shows.
- In Plane, light crosses the headline each time an agent sends a message.
- Every view shows the current step of Claude's plan under the activity line. The sentence above the plan shows as a headline, and Ollama reads it as a message.
- The window opens taller, at 1920 × 1200.
- PeekPal remembers the view last picked in the menu for each project.
- PeekPal remembers the last Ollama model picked for each project, or **No Ollama**, and starts new windows with it.

### Changed

- **The skill now needs [Node.js](https://nodejs.org/) 18 or later.** One launcher, `scripts/live.mjs`, starts PeekPal on macOS and on the untested Windows x64 preview.
- **Ollama stories now read Claude Code chats too.** If a model is selected, your messages to Claude and its replies go to that local model.
- **Every progress message now shows, as soon as it is logged.** Quotes, file names, paths and commands in it appear on screen. Only text that looks like a credential, or repeats a prompt or tool output word for word, is held back.
- When an agent's answer ends with a question to you, an Ollama headline now is that question, word for word.
- The headline has one source: Ollama while a model is on, else what your agents say. They no longer take turns.
- `npm run dev:godot` opens the skill and needs no server. It replaces `dev:godot-space`, `dev:godot-kart` and `dev:godot-plane`, as the menu switches views.
- `npm run show:godot -- <view>` shows the skill with sample activity and needs no server. It replaces `show:godot-space`, `show:godot-kart` and `show:godot-plane`. Plane is the default.
- `npm test` now runs the skill's checks.

### Removed

- **The server, its command line and its four viewers.** `serve`, `watch`, `export` and `report` are gone, with replay of deleted chats, automatic replay since your last visit and usage reports across projects. The `peekpal` command now opens the viewer. Tag `1.0.0` keeps the old code.
- The skill no longer starts from a story the server saved. Without a saved story of its own, it starts fresh. PeekPal leaves `~/.peekpal/usage.sqlite` in place and no longer reads it. It can hold usage of chats you have since deleted.

## 1.0.0 - 2026-12-24

First public release of the PeekPal skill for Codex Desktop and Claude Code on macOS.

### Added

- Install from one prompt that points at `skills/peekpal`. The folder is the complete skill, with no build step.
- A quick start in the English and Chinese READMEs, and a separate [terminal guide](https://github.com/yysun/peekpal/blob/1.0.0/docs/terminal.md) for the server and its demo.
- MIT license for the project and the skill.

### Changed

- The skill and the server are now separate products that share no files.
- The server and CLI moved to `server/`. The `npm run` commands keep their names.
- The server's viewers moved to `clients/`. Commands that name a viewer folder need the new path:

  | Before | Now |
  | --- | --- |
  | `godot` | `clients/living-type` |
  | `godot-space` | `clients/voyage` |
  | `godot-kart` | `clients/kart` |
  | `godot-plane` | `clients/plane` |

- The skill's version is now 1.0.0, matching the project. Earlier unpublished builds were numbered up to 1.3.0.

### Removed

- The skill's packaging script and release ZIP.

## 0.1.0 - 2026-12-24

First tagged version.

### Skill

- Four views of the current project's Codex Desktop and Claude Code chats: Plane, Voyage, Kart and Living Type. Switch between them in the same window.
- Live progress, tools, failed commands, token use and estimated API cost.
- Effects for Git commits across all worktrees of the repository.
- Replay of the last hour, day or week.
- Optional headlines and topics from a local Ollama model, for Codex chats only. The latest story is saved per project and account.

### Server and CLI

- `serve` and `watch` stream project stories and live activity from both agents.
- Stories written by a local Ollama model.
- Usage history with `export` and `report`.
- Godot viewers with automatic replay since the last visit.
