# Watch PeekPal on your iPhone

Run `npx "github:yysun/peekpal#semver:*"` in your workspace on Windows or Mac and open **PeekPal** on your iPhone. The phone runs its own Plane scene and responds to new work even if you switch views on the computer.

With both apps updated, the same light sweeps across the top left on both screens. When idle, the phone shows the name of the project on the computer. A linked worktree shows its repository’s name. During a turn it shows a line like **peekpal · Codex is working · 23s**. In landscape the tokens and cost appear on the right. The computer sends only that name, never the path. The phone clears it on disconnect. Existing pairings still work.

**The computer controls project switching.** One pairing covers every project, and the phone shows only the project named in the desktop window title, even when the desktop shows planes from other projects. It reconnects briefly when the computer moves to another project. To share one project, close other PeekPal windows and click the padlock on the computer. Chats in all linked worktrees show together. The lock applies to one window. After 15 seconds without an update, another authorized window can take over the relay while the first stays open.

## Fly offline

Open PeekPal to fly and hear music even before pairing. These controls work online and offline. Hold the phone upright or sideways with either edge down. At launch and after each screen rotation, hold it steady for about half a second to set the neutral angle. Lower the screen’s right edge to bank right in any orientation.

The plane cruises around 3,000 ft. At cruise the camera looks 8° farther down than on desktop. It follows the nose up as you climb. A full climb reaches about 5,000 ft and a full dive about 800 ft. Both heights vary with the route.

In portrait, the camera widens to fit the formation. The buttons sit above the status line. If the screen stays upright when you turn the phone, check Portrait Orientation Lock in Control Center.

| Gesture | What happens |
|---|---|
| Tilt the phone without touching the screen | Lower the left or right edge to turn that way. Tilt the top edge away to dive or toward you to climb. A climb needs less tilt: 14° is a full pull, and 22° a full dive. |
| Drag up and hold | Dive up to 2,200 ft below the route at up to twice normal speed. High ground can stop the dive sooner. |
| Drag down and hold | Climb up to 2,000 ft above the route. The nose stays up as the plane slows down. |
| Drag left or right and hold | Bank into a turn. A faster plane turns in a wider arc. |
| Drag diagonally | Turn while climbing or diving. |
| Drag with two fingers | Look around without steering. |
| Pinch or spread two fingers | Zoom out or in. |
| Tap a generated headline or topic | Read the filtered agent message (up to 300 characters). Tap the text again to return. |
| Tap the sky | Recenter tilt and show the buttons for five seconds. If the buttons or flight instruments are visible, the tap hides them instead and still recenters tilt. |
| Double-tap the sky | Return behind the plane. Ask for Git changes while connected, even when Relay is waiting. If the headline is gone, bring back the last summary. |

**Swipe for one stunt.** In free flight, flick one finger about an eighth of the screen’s short edge in under a fifth of a second. Swipe left or right to roll that way, down for a nose-up loop, or up for a nose-down loop. The camera stays on course.

Lift immediately and the plane finishes the move. Keep your finger down to steer through it or change direction. To do another stunt, lift and swipe again once the plane finishes. Slow drags, steady holds, diagonal drags and tilt steer without starting a stunt.

Small wings at the top of the screen are amber while tilt waits for a steady angle. When it is set they turn mint and fade. While you steer they stay mint and bank with the phone. Set the phone face up on a nearly flat surface for two seconds and the plane starts to level out. Pick it up and hold it steady for about half a second to set the new neutral angle. You can still tap the sky to recenter immediately. Resuming the app also resets the neutral angle. Motion readings stay on the phone.

You can hold a bank or dive without losing steering. A motionless phone within 5° of flat can look like a phone on a table. For a long dive, keep the phone slightly above that angle or drag up and hold.

Touch takes priority over tilt. Drag farther from your starting point for a stronger response. If you drag very far, the starting point follows your finger, so you can turn back at once. Use two fingers to move the camera without steering. After you lift the last finger, tilt steering resumes with the current angle as neutral.

**Try a dive and pull-up.** Tilt the top edge away for two seconds, level out for a moment, then pull back. The plane carries speed out of the dive and climbs farther than it could from cruise. Hold a climb and the nose stays up while the plane slows. Return to neutral to regain cruising speed.

After you tap **Fly home**, the planes steer themselves and ignore tilt. Dragging left or right cancels it and gives you control. Dragging up or down keeps you on course. A tight bank costs a little speed. When you let go, the plane keeps its new heading and eases back to its usual height. Near high ground the planes rise by themselves to stay clear of it.

The plane idles at 15% of working speed. When work starts, the view widens slightly, the propeller speeds up and four faint streaks pass the nose for 0.8 seconds. Steering by drag raises idle speed for about 30 seconds. During a dive the wing tips draw longer white trails and the engine gets louder. In a fast dive, streaks race past the screen edges. They fade as you level out, while airflow around the wings continues until the extra speed wears off. The same edge streaks appear on selected stunt descents. These controls affect only this phone. Music and stunts keep their timing.

**Feel what happens.** While PeekPal is open on screen, the iPhone vibrates briefly:

- a light tap for a new headline
- a firmer tap when a turn finishes
- a double tap when Codex or Claude asks a question
- a stronger pattern when a turn stops on an error or usage limit
- a light tap when tilt has its neutral angle and when you reach the greatest height
- a firm bump when you fly through a cloud. Brushing one with a wing tip gives none

News that arrives together makes one vibration. Tool calls make none, and neither does what was already running when the phone connects. Over the relay you feel headlines and questions, but not how a turn ends. To turn vibrations off, switch off **System Haptics** in the iPhone’s sound settings. These foreground vibrations stop while the phone is locked or another app is open. Watch alerts use separate system notifications.

**Fly through a cloud.** A quarter of the drifting clouds sit between 2,400 and 3,200 ft. Look for them around cruise height or dive toward the lower clouds. Both are more common over water. Brush the edge with one wing to pull a curl of vapor from that tip. A direct pass rocks the wings and opens a gap that closes behind the plane. Dive faster for longer wisps and a stronger bump.

Each plane reacts independently. When the plane you follow flies through a cloud, wisps sweep past the camera, the view briefly narrows and the propeller sounds muffled. The iPhone gives a firm bump. Fly through the thick part and warm sunlight breaks through as you emerge. Speech and music stay clear.

You keep your heading and control. A stunt, tumble or failed command’s crosswind takes priority over the bump and tap.

The iPhone targets 60 FPS during work and manual flight. After 30 quiet seconds it drops to 30 FPS. Touching the screen, steering by tilt or receiving new work brings it back to 60 FPS. The computer keeps its own 30 FPS cap.

The planes stay in free flight with the camera behind them, however long the phone is quiet. To see the whole Earth, pinch to zoom out. Double-tap the sky to return.

The buttons are icons:

| Button | What it does |
|---|---|
| Horizon in a circle | Show or hide the green [flight instruments](guide.md). The plane’s latitude and longitude appear below the compass as you steer. |
| Three planes or a gold square | Start the [airshow](#start-an-airshow) or cancel its remaining stunts. |
| House | **Fly home**. Faint until a home city arrives from the computer. |
| Plane | **Fly freely**, in place of the house during a flight home. |
| Gear | Phone settings. |

Dragging to steer hides the buttons. Tilting leaves them available.

Pair once to bring over your home city. Until a city arrives, the house is faint and the footer reads **Pick a home city on the computer**, also offline once you tap the sky. Choose a city in **Settings → Home** on the computer and connect. If Wi-Fi drops, flight continues while PeekPal retries. Live messages and speech stop. The next connection updates the city.

**Background playback** and **Watch alerts** are in Settings under the volume sliders. Both default to **On**. The phone remembers each choice. [Listening while locked](#listen-with-the-screen-locked-device-trial) can show private headlines.

## Phone settings

Tap the sky, then tap the gear at the bottom right. While live, the gear hides with the other controls after five seconds. It stays visible offline. The badge shows **Wi-Fi** for a direct connection to your computer or **Relay** for remote viewing, even when the phone itself is on Wi-Fi. **Reconnecting…** means the phone is retrying. **Disconnected** means you paused the connection.

| Section | What you can do |
|---|---|
| Sound | Set **Music**, **Sound effects** and **Voice**. Zero turns one off. Manage **Background playback** and **Watch alerts** here. |
| Computer | Pick a saved computer or **Automatic**. **Pair another**, **Rename** and **Forget** manage your pairings. |
| Connection | Check how the phone connects and which computer is sending updates. Choose **Relay only**, **Disconnect** or **Reconnect** without removing your pairing. |

**Wi-Fi · Direct to Mac 82016F** means the phone is connected directly to that Mac. With a shared Site, the picker might say **Access · Mac 82016F** while the status reads **Relay · From Windows F90501**. The phone is using the Mac’s saved access to watch the Windows PC. **Last from** identifies the most recent source when the feed goes quiet.

To stay on the shared feed even beside a paired computer, turn on **Connection → Relay only**. The switch appears once the selected computer has shared Relay access. The phone remembers this choice separately for each computer, including after a restart. If Relay goes down, the phone retries without switching to a nearby computer. Turn it off to allow direct Wi-Fi again. **Disconnect** still pauses both routes.

To add a computer, open **Pair iPhone** there, then choose **Pair another** on the phone. Tap the matching ID in **Nearby computers**. Compare the codes. **Cancel** returns to the previous computer. The six characters beside Windows or Mac in the desktop pairing window identify that entry in Settings. Always compare the full 12-character code when pairing.

Use **Rename** to save a nickname such as “Office PC” on this iPhone. Clear the name and save to restore the original label. The computer ID distinguishes computers with the same nickname.

To follow two computers, pair each one, turn **Relay only** off for both on this phone, then choose **Computer → Automatic**. The phone tries the last successful computer first and looks for a second saved computer on the same Wi-Fi. **Connection** lists each computer by ID. **Searching…** means the phone is still trying to connect. **Wi-Fi · 2** appears once both computers have accepted the phone.

Headlines identify their source. Speech from the second computer waits for the current line to finish. Both can keep sending headlines and speech during background playback if they were connected when you locked the phone. The computer shown beside **Auto** supplies the project details, planes, home city and Git changes. Choose a specific computer to follow it alone across restarts. Forgetting a computer returns to Automatic.

If one connection drops, the other keeps working. If neither computer can connect directly, PeekPal can use the primary computer’s Relay. A shared Site can carry both computers when the Site and phone are updated.

The app uses its saved levels as soon as it opens, even offline. The Mac sends no playback settings. The app ignores any levels sent by older Macs. Forgetting the last computer restores the three volume defaults and keeps your background playback and Watch alert choices.

Use **Disconnect** to pause even while searching. The phone stays offline through locking and unlocking until you tap **Reconnect**, select a computer or restart the app. You can fly on meanwhile, and the pairing stays.

The computer supplies messages, headlines and the home city. It also selects the voice engine and speaker for requested audio.

## Watch away from Wi-Fi

**Already using Relay?** [Update the relay first](../web/README.md#upgrading-relay), then update the computer and rebuild the iPhone app. The phone needs a relay that supports the new WebSocket connection even with **Voice** off. Direct Wi-Fi pairing works independently.

1. [Pair your iPhone over Wi-Fi](#first-flight) if you haven’t already. Keep your computer awake and PeekPal open.
2. [Connect your computer to a private ChatGPT Site](../web/README.md#private-sites-deployment). Once you see **Sites live**, you can skip the browser sign-in.
3. Connect your iPhone directly over Wi-Fi once more. The computer sends the viewing token over the encrypted connection. Repeat this step if the address or token changes.

When you leave that network, look for **Relay** on the phone. It switches back to **Wi-Fi** when you return unless **Relay only** is on.

When iOS reports no Wi-Fi, PeekPal skips local discovery and tries the selected computer’s configured Relay immediately. This may use mobile data. A computer without Relay waits for Wi-Fi. On a shared private Site, the computer picker selects saved access. The phone can receive both publishers through that access. To follow just one computer, select it on direct Wi-Fi.

**Relay · 2** means both computers have sent live updates in the last ten seconds. Check **Settings → Connection** for the sources. A quiet computer can still be connected. The badge returns to **Relay** when only one or neither is sending updates. The latest headline determines the project shown and the target of a Git check. When speech overlaps, one line waits for the other to finish, including during background playback. A newer line from the same computer can replace its pending line.

Update the shared Site first, then the iPhone app. Older iPhone builds, the browser and self-hosted Node show one publisher at a time. Two windows sharing one publishing key still take turns.

To identify the source on a shared Site, update PeekPal on each computer and keep iPhone sharing enabled for this phone. The phone matches a temporary feed ID against its pairings locally. Computer names and nicknames stay off the relay. **Relay · Source unknown** means the phone can read the feed but cannot match it to a paired computer.

With **Relay only** off and Wi-Fi available or still being checked, the foreground app gives local discovery four seconds and allows extra time for pending connections before trying Relay over a secure WebSocket. It switches back to direct Wi-Fi automatically. Relay receives the current roster, pending questions, headline and topics. Updated relays also send the filtered agent message with each live summary. With **Voice** above zero, the relay streams binary audio on that same socket. Each listening device tracks its own position. Detailed event playback and desktop controls still require a direct connection.

A private Site requires the separate desktop publishing key. The phone stores the Site service token in device-only Keychain and opens no browser. This token can read the private Site, including other content hosted there. Use a dedicated owner-only Site. Older Macs that send just an address still offer **Open relay** in a browser.

**Disconnect** pauses viewing. **Forget** on the phone removes its saved access. **If the phone is lost, rotate the Sites service token.** Forgetting a phone on the computer alone cannot revoke an existing copy of that token. After **Sites sign-in needed** appears, ask Codex to [refresh Site access](../web/README.md#private-sites-deployment) and reconnect a trusted phone over Wi-Fi. Sign out of any separate browser sessions on shared devices. After ten seconds of silence old activity disappears and the badge still shows **Relay**.

## First flight

1. Check the [desktop requirements](guide.md#from-a-terminal) and [build and sign the iPhone app](#developer-setup) if you haven’t already.
2. Join the same trusted private Wi-Fi. Keep the computer awake. Each computer pairs with one phone. Windows direct pairing requires the updated iPhone app. Building it still requires a Mac with Xcode. Windows has been tested over loopback. A signed iPhone trial is pending.
3. On the computer, run `npx "github:yysun/peekpal#semver:*"` in the folder you use in Codex or Claude Code. The phone shows every project this window follows. To share only this project, close other PeekPal windows and lock this one.
4. Click **Pair iPhone** at the top of the viewer. The pairing window opens at the bottom right. You can drag it, and the viewer and its settings keep working while it is open. The window shows a code right away. Open PeekPal on the phone and tap the chain icon, **Connect**, at the bottom right. Allow Local Network access on the phone and incoming connections for the viewer if asked. Tap the computer with the matching six-character ID in **Nearby computers**. An older Mac can appear as **Mac · Older viewer**. On Windows, allow Godot and Node.js only on trusted private networks.
5. Read the three groups of four characters on the **computer**. Compare them left to right with your **phone**. For example, if the computer shows `12AB 34CD 56EF`, every group on the phone must match. This example is made up. There is no permanent correct number.
6. If even one character differs, do not tap **Codes match** on the phone. Click **Cancel** on the computer and check the devices and network before trying again. The comparison expires after two minutes. The computer shows a new code whenever a phone leaves without confirming.
7. If all 12 match, tap **Codes match** on the phone. The computer needs no second click. Close its window once it says **Connected**. If it says so but your phone does not, another device answered first: choose **Forget iPhone** at once.
8. Look for the mint **Wi-Fi** badge. USB is optional. A wall charger is fine. Start a new Codex task in that folder, for example ask Codex to run the project's tests. The phone restores the current headline or story. Previous activity and message previews do not replay.

## How an event reaches the screen

```mermaid
flowchart LR
  C[Codex Desktop or interactive CLI] --> L[Local session logs]
  A[Claude Code] --> L
  L --> R[PeekPal workspace reader]
  G[Git worktrees] --> R
  R --> D[desktop viewer]
  R --> F[Select visible text and activity]
  F --> W[Godot secure WebSocket]
  W -->|Wi-Fi| P[iPhone Plane scene]
  P -->|After drawing a frame| W
```

The computer reads local activity from eligible sessions in the project the window shows. Its existing reader also checks Git. The sharing code rebuilds a small event with temporary identifiers. The phone animates that event locally. No video stream, browser, Node.js bridge or extra model is involved. On Windows, Node.js also advertises the viewer for discovery.

| New activity | What to look for in Plane |
| --- | --- |
| A turn starts | The plane wiggles its wings |
| A tool succeeds | Its name above the plane you follow, such as **read** or **command ×4**. Other planes name only commands and helpers. |
| An edit succeeds | The plane waggles again |
| First successful command in a turn | Barrel roll |
| A turn finishes after a minute or more | Loop, unless it leaves a question open |
| A tool fails | A rush of wind from either side pushes the plane off course. It dips and banks back. |
| A commit advances an observed worktree | Balloon and change counts |

The wing trails show how a turn stands, in the [same colors as on the computer](guide.md#what-you-see). Remote viewing through a relay sends no events, so there the trails show only work and open questions.

A green connection alone cannot tell you whether a new event arrived. A long pause between tools can look like ordinary flight. Git effects include other worktrees of the same repository and other authors.

The phone remembers whether Claude Code or Codex started work last. The first plane has that color, orange or blue, when you open the app again. On a direct Wi-Fi connection, the computer sends the tasks that are still running and the agent that started last. If the other agent worked while the phone was away, its plane flies in and takes the lead. Each plane keeps its color. When the other agent starts work, its plane flies in alongside the lead. The camera follows it once the previous lead is idle. Headlines alone leave the formation unchanged.

## Tap a plane for a stunt

Tap a plane to make it fly a random solo stunt, never the barrel roll or loop that mark a command and a finished turn. If it is another plane that is working, it first becomes the lead that the camera follows, and stays so while it works. A cartoon slide whistle sounds when each requested stunt starts, including a queued tap. Its name follows the plane in gold, just above it, for example **figure eight!**, whatever **Your messages** is set to. Tap the same plane during a solo stunt to queue the next move. The second trick gets a **×2** label, and later ones keep counting. The whistle rises with each move, and at **×3** the two nearest free planes copy the finishing move. The plane favors more elaborate tricks still in the shuffle. Let a move finish without tapping to end the combo. The stunt plays on the phone only. The tap also shows the buttons for five seconds.

## Start an airshow

Tap the sky, then tap **three planes** beside the home button. The formation performs all 32 stunts in random order. Each name appears in gold above the lead plane. The planes fly level for 1.5 seconds between moves while the Airshow track plays. The phone runs its own show, even offline.

In level free flight the show accelerates to 1.5 times working speed over 1.5 seconds. The view widens by 5° from idle. Longer, brighter wingtip trails and stronger wind and engine sounds follow the acceleration. Streaks pass the nose at launch and briefly on selected stunt descents. Automatic bursts start at least eight seconds apart. This limit never interrupts a dive you control. After the show, the plane eases back over two seconds. You can still climb or dive to change speed without changing the length of a stunt.

To stop, tap the **gold square**. If the controls have disappeared, tap the sky to bring them back. The planes finish the current stunt and skip the remaining ones. The music follows the active turns again. With two or more turns still running, you keep hearing Airshow tracks as the sets rotate.

## Pop a commit balloon

Tap a commit balloon to pop it with confetti and a short sound. Drag with two fingers to look around without popping it. Popping a balloon on the phone leaves the computer’s balloon and the Git commit untouched. The pop follows the phone’s **Sound effects** volume.

## See your current changes

A double-tap also brings back the last generated headline if the screen is empty. It stays silent and leaves a visible headline alone. A private ChatGPT Site can restore the current project’s last generated headline even after you reopen the app. Direct Wi-Fi and self-hosted Relay can recall a summary seen during the current connection. Plain messages, originals and topics are excluded. A project change or cleared message ends recall.

Tap the sky twice. A balloon comes up where you tapped, each time in another color, and stays for 12 seconds. From far away it comes up beside the plane instead. More changed lines make it larger. Tap it to see what is not committed yet, for example **3 files +120 −45 · 2 new**. It counts the whole checkout of the workspace, whoever made the changes. Above the counts, **main · 2 worktrees** shows the current branch and number of checkouts, including detached worktrees. The computer sends a shortened branch label and counts only when asked. The Git report excludes file and folder paths. You can ask over Relay even when no agent is working. Update Relay first, then the computer and phone. Keep the computer awake and sharing. If **Tool labels** is on, the phone adds the last file an agent edited since it connected. This needs a current version on the computer.

The two taps also turn the camera back behind the plane.

## Fly home

The phone shows the country under its own lead plane, for example **Over Japan · Flying home to Montreal**. The country disappears over water. The lookup uses the simulated flight path and works offline.

White dots mark the cities named on screen. Large cities have a ring around the dot and a bolder name. They fade in and out and stay clear of country names and planes. An amber ring and house mark home.

Once the phone knows your city, tap the screen online or offline and then the house beside the airshow button. A quick rising flourish plays as soon as you tap it. After any current stunt, the planes perform a 3.6-second **Victory Roll** together. At the top of the roll, they ease into the turn toward your city. The engine and music switch to working flight even when no agent works. The camera turns toward home at once and keeps it in the middle of the screen. A city beyond the horizon comes up there. As the planes start to circle, it glows under two bursts of fireworks and a soft chime. A view you turned yourself stays as it is. The planes circle for 30 seconds, then fly on by themselves. Tilting the phone does not disturb the trip. You can tap a plane for a stunt or start an airshow on the way. They begin after the Victory Roll. To cancel, tap the screen and then the plane button, or drag left or right. Tilt then starts from the angle you are holding. If the roll has started, the planes finish it and resume free flight. The Mac tells the phone which one: the city you picked as your home in its [settings](guide.md#settings), or else the main city of the Mac's time zone, such as **Toronto**. The Mac and phone use the same destination. Neither requests device location.

## Mirror the computer’s messages

Press **Escape** in the desktop live view or click the gear at the bottom right, then choose **Messages**. The same controls govern the phone. Settings apply across projects using the same preferences. One pairing covers every project on the computer.

| Desktop control | What appears on the iPhone |
| --- | --- |
| Your messages → On | The phone receives the filtered start of your message as a gold headline. |
| Your messages → Echo | The phone receives the selected model’s acknowledgment as a gold headline. Both modes use the same voice as agent updates over Wi-Fi or Relay. |
| Your messages → Off | New requests and acknowledgments stay hidden and silent. |
| Tool labels | When enabled, the plane can show a brief tool description, file name, search term or command excerpt. Off by default. |
| Event messages | Shows a word for each finished tool, such as **edit** or **command ×4**, **!!!** as the wind picks up, a pulsing **?** for an unanswered question form, and commit totals. Switching this off keeps the animations and sounds. |

**A gold [?](guide.md#questions-in-plane) stays above the plane that asked.** Answer the form or send a message in the original chat to clear it. The marker works with previews off. If you reconnect while a question is still open, the mark returns.

Update the iPhone app and, for remote viewing, the relay to see gold user headlines and umber commit reminders. Older viewers can show these in the regular headline color.

**Agent headlines are independent of Your messages.** In direct mode, the phone first receives the current visible progress headline, if any. Start a new task and watch for an assistant progress update. That text becomes a floating headline. A successful command can trigger a roll with no words. The final answer becomes a headline too.

**The four points beside the headline** are the desktop story’s topic names. When a story is active, the phone shows its headline and up to four names together, in the same order. Some topics can carry over from earlier updates. Reconnecting restores the current story. A story with two topics shows two. Direct progress has no topic list. The phone does not generate its own summary. Quotes, topic details and open tasks stay on the computer.

Both sources use the same desktop reader and display rules after log translation. The iPhone shows live Plane even if you switch scenes on the computer. The companion keeps its own layout and stays live during desktop replay.

**Use a trusted phone and Wi-Fi.** Pairing authorizes the project name, the current story headline and topic names, which agent they came from, your home city or that of your time zone, visible text, anonymous turn and tool handles, activity categories, outcomes, token counts, estimated cost, timing and Git totals, including the current branch label, worktree count and uncommitted changes when you ask. The reader filters some sensitive content. Progress, final answers, previews and labels can still expose names, paths, code, commands and private details. Disabling previews keeps your typed messages out of the preview stream but does not censor progress or answers. Stop sharing before sensitive work. No raw logs, tool output records or account IDs are sent.

The updated phone requests the display stream on each authenticated connection. Earlier activity-only builds do not request text. If both devices retain their pairing files, the updated phone starts mirroring display text on reconnect without another code.

## Listen on the phone

In [phone settings](#phone-settings), **Music**, **Sound effects** and **Voice** each start at 40% unless you saved a different level. The phone keeps your choices across updates, including zero. With Voice above zero, a paired iPhone on Wi-Fi requests new spoken headlines even when the computer is muted. Set Voice to zero to stop requesting speech. Music and effects also work offline.

When the last Codex or Claude Code task ends, music fades to 50% of your **Music** setting after two minutes and 5% after five. Music returns to your chosen level when work resumes or you switch genres with **Previous** or **Next**. If work is idle, either button restarts the two- and five-minute timers. Each fade takes five seconds, even with the screen locked. **Voice** stays at its own level. A quiet task still counts as active over Wi-Fi or Relay. Tapping the screen or receiving a headline leaves the timer alone. The slider stays where you set it. For example, a 40% setting gives 20% after the first fade and 2% after the second. Choosing to fly offline restores the selected level.

The bottom line shows the current connection and music, for example **Wi-Fi　♪ Ambient · Open Sky**. Tap the genre or track name to skip to the next shuffled genre on your phone. The new track keeps the same [activity](guide.md#switch-views) even during an airshow. Muting the music hides the track while the connection stays visible.

In **Settings → Voice**, choose Qwen, Kokoro or CosyVoice Wu on your computer to stream live headlines over encrypted Wi-Fi or a compatible private relay. Rebuild older iPhone apps to request voice, receive home city updates and ask for Git change counts with this desktop version. The phone never saves the audio. Set **Voice** to zero to stop requesting speech. Relay listening uses data even while locked and sends short clips of private speech through the relay. It can hold up to five half-second chunks per live snapshot. Treat its storage and backups as private. For remote listening, check the [Relay requirements](#watch-away-from-wi-fi). The system voice and replays stay on the computer. PeekPal can sound even in Silent Mode. Voice can play alongside other apps. iPhone media volume and output routing remain under your control.

```mermaid
sequenceDiagram
    participant M as Desktop viewer
    participant P as Paired iPhone
    opt Voice above zero
        P->>M: Request speech
    end
    M->>P: Live headline over encrypted Wi-Fi
    opt Phone requested speech and computer uses Kokoro, Qwen or CosyVoice Wu
        M->>P: Stream the spoken headline
    end
    P->>P: Apply local voice, music and effects levels
```

### Apple Watch alerts and Live Activities (device trial)

On iOS 16.2 or later, connect to your computer, raise **Music** or **Voice** above zero and allow notifications. With **Background playback** and **Watch alerts** on, PeekPal starts a Live Activity automatically. Lock your iPhone to receive alerts. Reopening the app ends the background session, and alerts resume the next time you leave. Tap the sky, then the gear, to change either setting. Turning off background playback also stops Watch alerts until you turn playback back on.

The Live Activity shows the project name on Wi-Fi or **Relay** remotely, status and the filtered headline. Anyone who can see your Lock Screen, Dynamic Island or paired Watch may read it. On iOS 18 and watchOS 11 or later, look in the Watch Smart Stack. A question takes priority even if another chat finishes. A paused or disconnected feed can leave a delayed card until the system refreshes it.

While listening, each new headline sends a notification with up to 256 characters of filtered text. Private details can remain in Notification Center after playback stops. Repeated snapshots and restored headlines stay silent. Questions and successful turns without an open question send separate generic alerts. Check **Watch → Notifications → Mirror iPhone Alerts From** for PeekPal. Wear and unlock your Watch and lock the phone. Apple chooses the receiving device and Focus can silence alerts. Check notification and Live Activity permissions separately in iPhone Settings. Denying either leaves playback available.

No audio session means no monitoring. Missed alerts do not replay. Relay skips incomplete event history and may suppress completions when the visible roster omits a question. There is no standalone Watch app. Apple controls wrist taps and may group notifications.

### Listen with the screen locked (device trial)

**Background playback is on by default**, including after an upgrade. Tap the gear and use **Background playback** to switch between **On** and **Off**. The choice stays on this phone. When iOS reports other audio, PeekPal switches to voice only, even with the app open. The other app keeps its media controls, including on CarPlay. When that audio stops, PeekPal can resume music at your saved level. Anyone nearby may hear private headlines even in Silent Mode.

For **voice only**, set **Music** to zero and keep **Voice** above zero. Switch apps or lock the phone while connected. PeekPal speaks new headlines over other audio, skips background sound effects and leaves Now Playing to the other app. Music stays muted even if that app stops. To stop speech, reopen PeekPal and mute Voice or turn off background playback. If iOS suspends listening during a quiet stretch, reopen PeekPal to reconnect.

1. For music and media controls, check for **Wi-Fi** or **Relay** and raise **Music** above zero. Switch apps or lock the screen.
2. The same player keeps the current track looping while the screen is locked. Use **Previous** and **Next** on the Lock Screen or in Control Center to move through shuffled genres for the same activity. When you return, the track keeps playing and music follows live activity again once the phone reconnects. New spoken headlines continue if Voice is on. Direct Wi-Fi also carries new message and commit cues. Flight and haptics pause. A sentence already underway can be cut off.
3. Look for **PeekPal** and its icon on the Lock Screen or in Control Center. The second line shows the current headline, or **Live agent updates** when there is none. It updates over Wi-Fi and Relay even when **Voice** is muted. Long headlines may be shortened. Anyone who can see the Lock Screen or connected media displays may see private details in the headline. Turn off **Background playback** to keep it off those displays.
4. If the connection drops, the media controls and Live Activity show **No network · Check Airplane Mode** when the phone has no network. Once a network is available, they show **Reconnecting** until updates resume. Local music continues while PeekPal retries for up to five minutes. With Wi-Fi it tries the same computer address first. Without Wi-Fi it can go straight to that computer’s authorized Relay over mobile data. A session that started on Relay retries that relay. Reopen the app to find a new computer address or return to Wi-Fi.
5. With the updated desktop and relay, **Relay** means the relay is reachable but the computer may be quiet or disconnected. Music and listening continue until you stop. Voice resumes with new lines, skipping interrupted or missed speech. A connection gap lasting five minutes, a relay access refusal or removing headphones ends playback.
6. An incoming call pauses music and clears speech. If iOS recommends resuming when the call ends, PeekPal continues the same track and reconnects for new spoken headlines. It skips lines interrupted or missed during the call. A call during reconnection starts a fresh five-minute retry window after playback resumes. If iOS withholds permission or terminates the app, reopen PeekPal to listen again.
7. **Stop** (or **Pause**) ends playback and cancels retries. Your saved switch stays on. Leaving again starts a new session if eligible.

**Battery and Relay.** The locked phone listens on a WebSocket without polling for updates. When Voice is on, speech arrives as binary messages on the same connection. The relay still checks for activity on the server. If the socket drops, the phone reconnects. It can use HTTPS to check access after a failed connection, but it cannot receive live updates on networks that block WebSockets. Update the relay before installing the new phone build.

While sharing is on, the updated computer sends filtered changes to the updated relay even without viewers. It sends no periodic heartbeat. A voice request expires within 12 seconds. On both Windows and Mac, local voice servers buffer more audio when speech arrives unevenly. Short lines can play as soon as they finish generating. The relay keeps only the current line’s short audio window. Speech from before listening started, interruptions, replaced lines and long network delays cannot be recovered. Use the current Site or Node relay with the updated app.

### CarPlay

With PeekPal music playing in the background, open **Now Playing** in CarPlay or check the dashboard media card. The latest headline appears below the PeekPal name. Passengers can see it even when **Voice** is muted.

Tested in CarPlay Simulator with a connected iPhone. In-car testing is still pending.

## What the code protects

```mermaid
sequenceDiagram
  actor You
  participant Mac as Desktop viewer
  participant Phone as iPhone
  You->>Mac: Pair iPhone
  Mac->>Mac: Make a candidate and show its code
  Mac-->>Phone: Bonjour name and public certificate
  Phone->>Mac: Request pairing over TLS
  Mac->>Phone: The candidate, for this connection only
  Note over Mac,Phone: Both derive the same 12 characters from certificate and candidate
  You->>Phone: Codes match
  Phone->>Mac: Confirmed
  Mac->>Mac: Save identity, verifier and sharing choice
  Mac->>Phone: Accept pairing
  Phone->>Phone: Save certificate and credential
  Mac->>Phone: Source status, running tasks, last agent, current headline and new events
```

Discovery only helps the phone find an address. The comparison ties this connection to the computer in front of you. It does not prove to the computer which phone answered: while the pairing window waits, another device on the same Wi-Fi could pair first and read what is shared. So pair on Wi-Fi you trust, and close the window if you do not go on. Never accept a code supplied in a chat. The next connection uses the saved certificate and credential. A different certificate cannot silently replace the paired computer.

The computer keeps its private key, certificate, credential hash and sharing choice in an owner-only file in `~/.peekpal/skills/iphone-*.json`. If you paired through the Finder trial, choose **Forget** on the iPhone and pair again. The iPhone stores the certificate and credential under the app's Library/Application Support. Separate files remember the paired home city and the phone’s own music, effects and voice levels. **Forget** clears only that computer’s pairing, relay access and home city. Volume overrides reset when you forget the last computer. The phone retains both background playback and Watch alert preferences. These are files with OS access controls, outside Keychain. Protect backups and never share these files or the trial directory.

## Reopening, locking and stopping

```mermaid
sequenceDiagram
  participant M as Computer
  participant P as iPhone
  M->>P: New events
  Note over P: Lock or leave with listening off
  P--xM: Connection closes or times out
  Note over M: Quit or restart the computer
  Note over M: Reopen PeekPal in any project
  M->>M: Restore enabled pairing and advertise
  Note over P: Unlock and return to PeekPal
  P->>P: Look up the computer again
  P->>M: Verify certificate and present saved credential
  M->>P: Current status, visible headline and new events
```

- **After a computer restart**, run the same command in any project. No login item runs. Either device can open first. There is no 30-minute session limit.
- **When the viewer restarts or moves to another project**, the computer accepts the phone while it reads session history. You may see **Connected · Waiting for activity** first. The open phone app retries the last connected address while Bonjour looks for changes. It checks the saved certificate every time and never saves the address to disk.
- **After locking**, return to the foreground to view updates. [Background playback](#listen-with-the-screen-locked-device-trial) keeps music playing during brief outages and retries the paired connection or authorized Relay. The phone clears old activity and retries. It restores the current direct headline or story when one exists. Missed events do not replay.

### Force a fresh connection

Use either device if the display looks stuck, even when it says **Live**. You only need one of these actions.

- **iPhone** — Tap the screen, tap the gear and choose **Disconnect**, then **Reconnect**. If the button already says **Reconnect**, one tap searches for the computer again. Before pairing, tap the chain icon at the bottom right.
- **computer** — Click **iPhone connected** or **iPhone waiting** at the top, then **Reconnect**. This restarts the Wi-Fi listener and advertises the workspace again. Leave the phone open. If sharing is paused, resume it first.

Both actions keep your saved pairing. Look for the mint **Wi-Fi** badge and the current headline. If one device lost its pairing, reconnect cannot recreate it. Choose **Forget iPhone** on the computer and **Forget** on the phone wherever the old pairing remains. Then click **Pair iPhone** and compare both codes again.

### Manage access

- **Pause** by clicking the computer's **iPhone connected** or **iPhone waiting** button and choosing **Stop sharing**. This survives a restart. Use **Resume iPhone** then **Resume sharing** to return.
- **Revoke** with **Forget iPhone** on the computer. Then open the phone settings, tap **Forget** and confirm. Use both steps when replacing devices. Forgetting on the phone alone leaves the computer reservation in place.
- **Quit** closes the computer listener for this run. The next launch restores your previous sharing choice.

## If the phone does not connect

| Symptom | Check |
| --- | --- |
| Relay | The relay is connected. The computer may be quiet or disconnected. If new activity fails to appear, wake the computer and check **Settings → Relay**. |
| Relay · Site paused, Windows paused or Mac paused | Check whether the computer viewer can read your session. |
| No network | Check Airplane Mode, Wi-Fi and cellular data. PeekPal reconnects automatically when a connection returns. |
| Reconnecting… | The phone retries automatically. Check the network, **Settings → Cellular** and whether the network and relay proxy allow WebSockets. |
| Relay refused access | Check that the relay is up to date and **Settings → Relay** shows a live connection on the computer. Reconnect over direct Wi-Fi to refresh the phone’s access. |
| No music or engine | Check the sliders in the [phone settings](#phone-settings). Check the iPhone media volume and selected output. The engine fades when the camera pulls away. |
| Looking for PeekPal | Tap the chain icon at the bottom right to restart Wi-Fi discovery. Use the window with **Pair iPhone** at the top. If the button is missing, close the older viewer and run the command again. Check iPhone Local Network permission, shared Wi-Fi, desktop firewall and guest network isolation. |
| Waiting for activity | Send a message in Codex or Claude Code on the computer. If the viewer window is locked, use a chat in that project. A nested folder counts as a separate one. |
| Multiple accounts | The desktop reader paused because it found competing Codex accounts. The reader continues eligible Claude Code activity if available. Resolve the Codex account conflict on the computer. |
| Source unavailable | Check access to local session files on the computer. |
| Reopen PeekPal | Sharing changed in another window. Close the stale window and run the command again. |
| Another window is sharing | For direct Wi-Fi, only one PeekPal window can share with the phone. Close the other window to let this one take over. |
| Reconnecting after changing builds or losing a pairing file | Reopen PeekPal with the original history folder. If either identity is lost, forget on both sides and pair again. |
| Could not save | Check disk space and folder ownership. A session-only pairing can require pairing again. Verify a stop was saved before relying on it across launches. |
| App will no longer launch | Check development signing in Xcode. Signing renewal is separate from Wi-Fi pairing. |

The phone includes a Noto Sans SC fallback for Chinese text in the 3D scene. Its [SIL Open Font License](../experiments/iphone/fonts/OFL.txt) ships with the app.

The phone keeps terrain at N=82. Its 3D scene renders at 85% scale with 2× MSAA to reduce GPU work. Fine edges may look softer. The UI retains its original resolution.

The iPhone uses [app/icon.png](../app/icon.png), a 1024 × 1024 opaque export of the [PWA artwork](../web/viewer/src/peekpal-icon.png). After replacing it, run `swift tools/dock-icon.swift` from the repository root to refresh the padded macOS Dock icon. Run `stage.sh` again so Godot generates the iPhone icon sizes on export.

The iPhone launch screen and Godot’s splash on iPhone and desktop share one [2048 × 2048 Plane capture](../app/splash.png) with sample data. It fills the screen or window and crops the longer sides. On a phone only the middle 46% of the width and height shows in both portrait and landscape, so the headline and the orange plane stay inside it. `stage.sh` copies it into the phone project. To change it, keep it square, replace it, then stage and build the phone app again. `build.sh` names the image after its contents because iOS can keep showing an old launch image with the same name. Plain blue can show briefly after an update. Godot reads only PNG for its own splash.

Discovery uses Bonjour (`_peekpal._tcp`, UDP 5353). Nearby devices can see the platform and a stable prefix of the public certificate digest while sharing is enabled. Windows uses a private IPv4 address on Wi-Fi or Ethernet with a gateway, preferring Wi-Fi. macOS uses `en0` and keeps `peekpal-plane.local` for older phones. TCP 47630 supplies the public certificate. TCP 47631 carries encrypted WebSockets. Use a trusted LAN and keep these ports off the public internet.

## Developer setup

Use a Mac with FFmpeg on the PATH, Godot 4.8 and its iOS export templates, Godot installed in Applications, and Xcode with a personal development team provisioned for the demo. Pair the phone with Xcode, enable Developer Mode and unlock it. The build updates the original `com.yysun.peekpal.demo` app in place. Use the same signing team to keep the pairing and sound settings. Keep matching builds for rollback. Phase 2 temporary tickets are ignored.

The export uses the Ruby gem `xcodeproj` (tested with 1.27.0). Install it with `gem install xcodeproj` if missing. The same development team must sign the embedded `com.yysun.peekpal.demo.activity` extension. If signing fails, open the generated project in Xcode and provision both targets.

From the repository root, with the trial viewer closed, substitute your own values.

```sh
cd experiments/iphone
export PHONE='your-device-identifier' TEAM='your-team-id'
./stage.sh
./build.sh
```

Return to [First flight](#first-flight) to connect the phone. The native phone entry point is [phone.gd](../experiments/iphone/phone.gd). The desktop integration lives in [common/iphone](../app/common/iphone/).

For developer verification, quit sharing viewers first. Run these from the staged experiment directory on a trusted test network. The test drives two local Godot windows and advertises a disposable workspace.

```sh
godot --headless --path .run/mac --script "$PWD/test_projection.gd"
python3 trial.py
```

While listening in the background, **Drawn** acknowledges receipt of an event without rendering it. In the foreground, a desktop **Drawn** line measures from accepting an event at the sharing code through the phone's post-draw acknowledgement and back. It excludes the delay before the session reader sees an event. The Desktop controls headline timing. The phone draws each headline when the computer presents it, with no second queue. The phone's Documents/live-fps.json records frame count and elapsed milliseconds for the first complete connected minute. Check the timestamp to avoid reading a prior run.


### Check audio in a signed build

Test the packaged tracks directly because the loose project can still play raw Ogg files when an export would fail. In the trial build, Documents/live-mix.json records the most recent mixer check after levels settle. It contains player states, gains and output peak, with no audio samples. An active mixer does not establish that sound reached the speaker.

```sh
cd experiments/iphone
godot --headless --main-pack "$PWD/.run/device/Build/Products/Release-iphoneos/PeekPalDemo.app/PeekPalDemo.pck" --script "$PWD/test_export_audio.gd" --quit-after 120
```
