# Changelog

## Unreleased

### Added

- On desktop and iPhone, tap the genre or track name beside **LIVE** to skip to the next shuffled genre. The music stays in Idle, Working or Airshow.
- Impressionist and Lo-Fi Hip-Hop join the live soundtrack. Each has an Idle, Working and Airshow track. In the Impressionist set, Swifts turns the theme from Waterlines into a faster Airshow finale. The private web viewer needs an updated relay to play the new sets.
- Bossa Nova joins the music rotation. Café Brasileiro plays at idle, Copacabana accompanies one active turn and Voo Livre plays for two or more turns or a manual airshow.
- In Plane on desktop and iPhone, each aircraft can brush a cloud with one wing or fly through it. Look for curls of vapor, a brief wing rock and a gap that closes behind each plane. Only the plane you follow adds moving mist and muffles the propeller. Sunlight breaks through as you emerge from dense clouds. The iPhone also gives a firm bump.
- The iPhone vibrates briefly for a new headline, a question, and a turn that finishes or stops on an error. In flight you feel when tilt is ready and when you reach the greatest height.
- In Plane on desktop and iPhone, streaks sweep past the screen edges on selected stunt descents. On iPhone, a fast manual dive also brings them into view until you level out.

### Changed

- In Plane on desktop, iPhone and the web, working trails stay bright even in steady cruise. Stunts leave longer arcs that trace a full roll. Idle cruise clears both trails immediately. Short dashes mark a wait for a helper.
- One window now shows the working chats of the whole repository. A chat in a linked worktree gets its own plane beside the others, and its messages join the headlines, topics, usage and replay, also on your phone and in the browser. Before, the window showed one folder and jumped to another worktree with each new turn there. It still follows turns into other projects unless locked. Two Codex accounts used within a day in any of the worktrees now pause Codex for the repository.
- Headlines and speech start sooner after a pause. Ollama keeps its model loaded for 10 minutes after a headline instead of 1. With **Play on this Mac** on, Qwen loads when PeekPal opens and stays loaded when it follows a turn to another project.
- With an Ollama model on, headlines now say what the agent did, such as “I ran the tests and they all pass”, instead of summarizing the result. They are full sentences that sound natural when read aloud, so they are a little longer.
- A spoken headline now stays until it has been read, instead of being cut off by the next one. Every headline still shows. When several wait, only the newest is read aloud. Questions are always read and don’t wait for the line before them.
- When PeekPal follows a turn to another project, headlines that are still waiting show first, for up to 30 seconds. Before, they were lost.
- In Plane on desktop, iPhone and the web, wing trails now show how a turn stands instead of the last event. They have the plane’s own color while it works, dashes while it waits for a helper, yellow while a question is open and red for 5 seconds after an error or usage limit. An idle plane leaves none. Each plane uses all 12 bright stunt colors once per shuffle, with the same color on both wings. Helper dashes, questions and errors still take priority.
- In Plane, every successful tool shows its name above the plane you follow, such as “read” or “command ×4”. The other planes name only commands and helpers. Before, only edits had a name. **Event messages** turns them off. A plane with an open question now stays in view when they are off.
- In Plane, a loop now means a turn is done. It flies when a turn of a minute or more finishes, and a plane beside the main one stays until its loop is over. Before, the third successful command looped. Tapping a plane or pressing **Space** no longer picks the loop or the barrel roll. The airshow still flies all 32 stunts. The browser viewer needs an updated relay for it.
- While Codex waits for a helper, the status says “working with a helper”. Each helper that completes counts as one finished tool.
- Claude no longer shows as finished while a helper it started still works. The status says “working with a helper” until the last one has reported and Claude has answered.
- The status says “waiting for you” while Claude waits for an answer to its question form, and after a turn that left a question open. A turn that ran into a usage limit says “hit its usage limit”. The browser viewer needs an updated relay for the new words. Until then it keeps the old ones.
- Reverie’s low swells and Momentum’s high wind replies are softer. Night Express leaves more space after one keyboard chord, and Fly By shortens an early horn reply.
- Retro Synth changes activity without the usual volume swell where shared parts overlap. On desktop and iPhone, the message sound stays clearer during spoken headlines.
- Plane on desktop and iPhone has an atlas look. Country names are cream capitals, and large cities have bold names and ringed dots. Italy’s name sits on the sea beside it, away from the mountains.
- In Plane on desktop and iPhone, only cities with a name on screen get a dot. Large cities are named first. City names fade in and out and stay clear of country names and planes.
- Minimizing the desktop window now stops its drawing and frees the GPU for Ollama. Headlines, voice and sharing keep running.
- Plane on desktop and the iPhone app open on a new picture. On iPhone it fits both portrait and landscape. The old one was cut off in portrait.
- On iPhone, tokens and cost show only in landscape. In portrait they would take a second line.
- On iPhone, Plane carries speed out of a dive. Pull up to trade that speed for a higher climb. Tilting back takes less effort than tilting into a dive. The nose rises more visibly in a climb. The nose stays up in a held climb, and turns widen at high speed. Tilt and drag use the same flight controls.
- On iPhone, tilting no longer cancels **Fly home**. Before, a lean of a few degrees could end the trip as soon as you tapped the house. Turn it on and off with the button. Dragging left or right also ends it. Stunts and the airshow still play on the way.
- In Plane on desktop and iPhone, 30 quiet seconds no longer pull the camera back to the whole Earth or move the planes to your home city. They stay in free flight. Zoom out to see the whole Earth, and press **H** or tap the house to fly home.
- On iPhone, **Fly home** stays for 30 seconds instead of one lap.
- On iPhone, the footer shows the flight home while the relay is unreachable. Offline without a home city, it says to pick one on the Mac.
- On iPhone, set the phone down face up for two seconds to stop tilt steering. Pick it up and hold it steady for about half a second to recenter automatically. Tilt steering also starts sooner after launch and screen rotation. The small wings at the top are amber until the angle is set, then turn mint and fade. Tapping the sky still recenters immediately.
- Plane on desktop, iPhone and the web cruises quietly at idle, shows brief wind streaks when work starts and on selected stunt descents and accelerates to 1.5 times working speed during airshows. The camera widens, wingtip trails widen and the engine and wind rise. Stunt timing and frame rate limits stay the same.
- The Plane browser viewer and native iPhone app now target 60 FPS during activity and 30 FPS after 30 quiet seconds. The desktop viewer stays at 30 FPS.
- The Plane browser viewer shows country names on the terrain and marks nearby cities. City labels stay upright as you turn the camera. It has the same atlas look and names large cities first.
- In the Plane browser viewer, clouds and aircraft cast shadows across land and water. Sunlight glints on the sea, and the edges of the wings and fuselage catch the light as planes bank.

### Fixed

- Qwen no longer goes on for many seconds, or minutes, when it misses the end of a headline. Each line now has a time limit that follows the length of its text.
- Kokoro no longer leaves out numbers and words its dictionary lacks, such as “18”, “labels” or “GitHub”. It works out regular forms and compounds, and spells out words it can’t work out. In Chinese headlines it reads numbers in Chinese, and English words it lacks in their basic form or letter by letter.
- A Codex chat with a very large log now shows up in seconds instead of minutes after PeekPal opens. Codex can write gigabytes for one chat, for example when it listens to recordings.
- The iPhone reaches the relay sooner after it leaves Wi-Fi. Its search for the Mac could hold up the relay request until it timed out, several times in a row. Rebuild the iPhone app to get this.
- The iPhone keeps its saved key for a private Site when the Mac viewer restarts. Leaving Wi-Fi in that moment could stop remote viewing until the next direct connection.
- When the relay fails, the iPhone now says why: **No internet**, **Cannot reach relay**, **Relay timed out**, **Relay refused access**, **Relay sent a bad reply** or **Relay error** with its code. These replace **Relay unavailable**. Rebuild the iPhone app to see them.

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
