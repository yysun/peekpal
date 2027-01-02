# PeekPal views

On macOS or native Windows x64, run `npx "github:yysun/peekpal#semver:*"` in the folder your agent uses, or ask the agent to run it there. See [first launch](#from-a-terminal) for requirements. Keep the window private. Progress messages and final answers from the matching local Claude Code and Codex chats can appear on screen, and so can the start of your own messages.

## Launch shortcuts

Before opening the viewer, the development build adds `~/Applications/PeekPal.app` on macOS or **PeekPal** to your Windows Start menu. Open it from Spotlight or Start to follow new tasks across projects. Like the Desktop shortcut, it runs the latest tagged release through npx. Keep Node.js and Git installed.

If you delete the shortcut, the next launch of the development build restores it. If another item has the same name, PeekPal leaves it alone and prints a warning. The viewer still runs.

For an additional shortcut, open **Settings → Shortcuts** and choose where to add PeekPal. Each shortcut runs the latest tagged release through npx. You can also run one of these commands without opening the viewer.

| Destination | Command |
| --- | --- |
| Codex toolbar | `npx "github:yysun/peekpal#semver:*" --add-to-codex` |
| Claude Code | `npx "github:yysun/peekpal#semver:*" --add-to-claude` |
| Desktop | `npx "github:yysun/peekpal#semver:*" --add-to-desktop` |

- **Codex toolbar** adds **Run → PeekPal** to the selected Git worktree’s `.codex/environments/` or the current folder outside Git. Check the folder in Settings first if PeekPal has switched projects. With multiple environments, add the action manually to the active one. Use `npx --yes "github:yysun/peekpal#semver:*"` as its command. To remove it, delete just the PeekPal action.
- **Claude Code** adds a personal `/peekpal` skill that opens the viewer in the chat’s working folder. Remove its `skills/peekpal/SKILL.md` from `CLAUDE_CONFIG_DIR` or `~/.claude` to uninstall it. Existing commands and custom skills are left alone.
- **Desktop** creates `PeekPal.app` on macOS or `PeekPal.lnk` on Windows. Both shortcuts run `npx` in a separate folder and follow new turns across projects. Keep Node.js and Git installed. On Windows a minimized terminal closes once PeekPal has started. To remove it, delete the desktop item. If you move Node.js, delete the old shortcut and add it again.

## Follow projects

An unlocked desktop window shows active chats across eligible local projects. The window title tells you which project is selected for messages, stories, replay, Git and sharing. Other projects contribute activity and question indicators, plus spoken agent updates when desktop voice is on. In Plane, each chat that is working or has an open question gets its own plane, up to eight. When active chats have different repository names, each plane shows its repository name underneath between event labels. Gold marks the repository whose headline is on screen. Linked worktrees share their repository’s name. Outside Git, the folder name appears instead.

When another repository is working or waiting for an answer, each new desktop headline starts with the selected repository name. Plane puts it in gold above the message. Voice reads the message without the repository label.

When idle, the top left shows the project name with the same light sweep as the activity line. During a turn, the name and activity animate together, as in **peekpal · Codex is working**. Usage stays on the right. Hover over the padlock to see the full project path. When a new turn starts in an eligible local Codex or Claude Code chat of another project, the same window follows that project, even if the previous one is still busy. Tool activity, replies and old conversations never take over. If several turns start together, the latest timestamp wins. Once a window has a verified Codex account and user, it stays with that identity, even as it follows Claude Code into another project.

Click the open padlock beside **LIVE** at the bottom left to lock the window. A solid, closed padlock means the project is locked. Click it again to bring back other active chats and resume automatic switching. A lock holds the local Git repository: its main folder and all its linked worktrees, wherever you click it. The lock stays when a worktree is deleted. If that was the folder the window opened in, the next turn in the repository moves the window to a folder that exists. At the top left, a linked worktree shows its repository’s name. Hover over the padlock to see the folder. A separate clone stays out. If you started in a subfolder, PeekPal reads the corresponding subfolder in other worktrees. Outside Git, the lock holds the exact folder. After unlocking, the next new turn can switch projects. New windows start unlocked.

Switching projects keeps your current view. During replay, photo mode, Settings or iPhone pairing, PeekPal waits until you return to live viewing before switching. It gives queued headlines up to 30 seconds to finish. After that it waits for the current line and any summary already in progress, then carries the remaining agent updates into the new project’s local speech queue. **LIVE** in the footer means you are watching the current feed, even while the agents are idle.

**Lock before sharing your screen.** An unlocked window can show project names and activity from other local chats. Locked or not, the window shows messages from chats in every linked worktree, and so do your phone and browser. Messages, replay and the four topics cover them all. The saved story belongs to the folder the window opened in. The iPhone pairing, relay, headline source and voice playback settings cover every project on this computer.

**To share just one project over Relay, close other PeekPal windows and lock the one you want.** The lock applies to one window. After 15 seconds without an upload, another authorized window can take over the relay and show its own project, even if the first window is still open. While sharing is on, the computer sends filtered changes even when nobody is watching. Choose **Settings → Relay → Stop** to pause uploads. [Upgrading Relay](../web/README.md#upgrading-relay)

## Storage

PeekPal stores data in `~/.peekpal` under your OS account. All projects share settings, the last selected view and model, iPhone pairing and relay preferences. PeekPal keeps stories separate by project and Codex account when available. Codex and Claude Code keep their own session logs.

If you used `PEEKPAL_HOME`, your files stay in the old folder. PeekPal no longer reads that setting. Check your message and sharing preferences before starting work, then pair your iPhone again if needed.

## Switch views

Use the picker in the bottom right, or append a view name to the command. Changing views keeps the current workspace. A paused replay stays at the same position.

| Command | View |
| --- | --- |
| `npx "github:yysun/peekpal#semver:*" plane` | Propeller planes fly over a small Earth. Also accepts `plan`. |
| `npx "github:yysun/peekpal#semver:*" voyage` | A ship passes stars and floating headlines. |
| `npx "github:yysun/peekpal#semver:*" kart` | Karts race through a park. |
| `npx "github:yysun/peekpal#semver:*" live-type` | Living Type animates progress as text. Also accepts `living-type`. |

Without a view, PeekPal focuses the existing window, or starts in the view you last picked in the menu, in any project. At first that is Plane. A view you name wins for that window and does not change the pick. Close the window to stop.

If you quit while minimized, PeekPal reopens minimized for the same launch folder and session homes. Restore it from the Dock or taskbar before quitting to open it normally next time. The [project lock](#follow-projects) still resets at launch.

On macOS, the window may briefly appear and take focus before it minimizes.

In live Plane view, click one plane for a solo stunt or press **Space** for all planes to perform the same stunt together. Clicking another plane that is working also makes it the lead. The camera follows it for as long as it works. If a plane is mid-stunt, the group waits for it to finish. Both controls draw from the same 30 stunts in random order, including a figure eight, a hammerhead and a corkscrew. All 30 play before the list reshuffles. The barrel roll and the loop are left out, since they mark a command and a finished turn. When a solo stunt starts, its name appears in gold above the plane. Click the same plane during a solo stunt to queue one more. The second move gets a **×2** label, and later moves keep counting. The whistle rises with each move, and at **×3** the two nearest free planes copy the finishing move. Each step favors more elaborate tricks still in the shuffle. Let a stunt finish without clicking to end the combo.

Press **I** in live Plane on desktop to show or hide the green flight instruments in the lower left. Below the compass, latitude and longitude track the plane you’re following on PeekPal’s globe, even during stunts. The artificial horizon shows pitch and roll. The speed gauge shows **PT** (PeekPal speed). Each Godot unit per second equals 100 PT. Normal working speed is 620 PT. Altitude uses simulated feet. On macOS and Windows, PeekPal requests HDR only while the instruments are visible. When the display and renderer support HDR, the green can reach up to 1.75 times the brightness of white. Otherwise it stays at normal brightness.

Press **P** in live Plane for photo mode. The controls, status bar and small activity labels disappear. Live headlines, city names and the home marker stay visible. Drag or zoom to frame the view, then use your usual screenshot shortcut. Press **P**, press **Escape** or click to bring the controls back. Check the headline before sharing a screenshot.

At idle the planes cruise at 15% of working speed. When work starts, the view widens by 2°, the propellers spin faster and four faint streaks pass the lead plane’s nose for 0.8 seconds. Wingtip trails show [how each turn stands](#what-you-see).

Clouds sometimes cross the formation at cruising height. Watch each plane as it enters. A wingtip graze leaves a curl of vapor on that side. A direct pass rocks the wings and opens a gap that closes behind the plane. Faster passes leave longer wisps. When the plane you follow flies through a cloud, moving wisps briefly narrow the view and muffle the propeller. Fly through the thick part and warm sunlight breaks through as you leave. Music and spoken headlines stay clear. The planes hold their course, and stunts and crosswinds take priority over the bump.

Press **Q** to queue a fresh shuffle of all 32 stunts for the entire formation. Each stunt’s name appears in gold above the lead plane as the move begins. The planes fly level for 1.5 seconds between moves while the Airshow music continues. Press **Q** again to cancel the remaining stunts without interrupting the current one. During replay, **Space** pauses or resumes playback.

In free flight the airshow accelerates to 1.5 times working speed over 1.5 seconds. The view widens by 5° from idle, the trails grow longer and wider, and the engine and wind rise. Airflow appears for 1.2 seconds at launch and briefly on selected descents in loops, spiral dives and hammerheads. During those fast descents, streaks also sweep past the edges of the screen in the chase view. The center stays clear. Solo stunts use the same cues. Automatic bursts start at least eight seconds apart. The formation eases back over two seconds when the show ends. Stunt timing stays the same. Flying home still slows the formation near the city.

The live engine follows the plane in focus. It revs as the plane speeds up or starts a stunt and fades as you zoom out. Music plays in every live view and continues when you switch views. Each window shuffles seven sets once. Each set has an equal chance of playing first. When a track nears its end, the next set fades in. All seven play before the order repeats.

Click the genre or track name beside **LIVE** to skip ahead in the shuffle. The new genre keeps the same activity. For example, if you skip from Jazz to Ambient while working, Night Express fades into Sunward.

| Set | Idle | Working | Airshow |
|---|---|---|---|
| Orchestral | Reverie | Momentum | Crescendo |
| [Jazz Funk](jazz-funk.md) | Side Street | Night Express | Fly By |
| Retro Synth | Moonrise | Orbit | Supernova |
| [Ambient](ambient.md) | Open Sky | Sunward | Updraft |
| [Bossa Nova](bossa-nova.md) | Café Brasileiro | Copacabana | Voo Livre |
| [Impressionist](impressionist-piano.md) | Reflected Light | Waterlines | Swifts |
| [Lo-Fi Hip-Hop](lo-fi-hip-hop.md) | Night Shift | Open Tabs | Overpass |

Activity changes stay within the same row. Each activity counts down only while it plays. The player matches tracks to −26 LUFS, then raises Open Sky and Sunward by 2 dB before applying your volume controls. [Orchestral](orchestral.md) and [Retro Synth](retro-synth.md) use 64-beat loops. Jazz Funk keeps the original recordings at their full lengths. Ambient, Impressionist and Lo-Fi Hip-Hop use 96-second loops. Bossa Nova uses two-minute loops. Transitions normally last four beats at 128 BPM. Side Street runs at 102 BPM, so the player shortens its crossfade with other rhythmic tracks to one beat of the 128 BPM clock.

In every live view, you hear **Idle** with no active turns, **Working** with one, and **Airshow** with two or more. A turn stops counting when it ends or goes quiet for 15 minutes. Multiple tools in one turn still count as one turn. The music keeps rotating across sets, and the planes keep flying normally.

On Mac and Windows, music fades to 50% of your chosen level after two minutes with no active tasks and to 5% of that same level after five minutes. New work brings it back over five seconds, even during a fade. Each downward fade also takes five seconds. With **Main** at 40% and **Music** at 100%, you hear 20% after the first fade and 2% after the second. Your sliders, voice and effects stay unchanged. Quiet tasks still count. Changing views or skipping a track keeps the same timer. A manual airshow uses your usual music level until it ends. Windows users need the development build for idle fading until the next release.

In Plane, flying home also plays Working when no turn is active. **Q** takes priority over the turn count and pauses automatic rotation. You can still skip to another genre’s Airshow track during the show. When you stop the show or it ends, rotation resumes using the current turn count. Clicking a plane or pressing **Space** keeps the current score.

Click a plane or press **Space** for a cartoon slide whistle when the stunt starts. A formation gets one whistle. Automatic stunts and the **Q** airshow use engine and wind effects without a whistle.

A sparkling chime marks a new commit, a quick rising flourish plays when you start flying home, and a rising double pop signals your message. When a tool fails, you hear a brief rush of wind. Several commits at once sound once. While a headline is read aloud these sounds are quieter. They follow **Sound effects** in Settings.

In **Settings → Sound**, turn on **Play on this Mac** or **Play on this PC** for music, engine and effects. **−** and **+** change their combined volume in 10% steps. **=** also raises the volume. The viewer starts at 40%. [Settings](#settings) has separate volumes for music and sound effects, and keeps your changes for the next window. Replay has no music or sound effects. To hear only spoken headlines over another app, turn **Play on this Mac** off in **Sound** and on in **Voice**. The Mac keeps speaking when minimized.

[Your messages](#your-messages-on-screen) use the headline area, leaving the cockpit clear. A quick agent reply waits until the headline has had time to display and the voice has finished.

After a successful turn, PeekPal checks the worktree once. An **umber headline** in Plane shows the uncommitted file count and branch or worktree number after the chat update. It counts staged, unstaged and nonignored new files across the checkout, including edits from other chats. When files are uncommitted, the reminder also counts local branches with commits outside local `main`. It skips this count if it is zero or there is no local `main`. A squash merge can leave a branch in the count because its original commits are still outside `main`. The previous agent headline returns after the reminder unless a new message replaces it.

Once a reminder appears, PeekPal waits **15 minutes per worktree** before showing another, even if the file count changes. Chats in the same worktree share that wait. The next successful turn after the wait can trigger a reminder. Nothing plays just because time ran out.

A clean turn-end check or a change to the checked-out commit resets the wait. For example, if you commit some files, the next successful turn can remind you about the rest. Switching projects keeps each worktree’s wait in that window. Closing the window clears it.

All views and Voice include the repository name with the count when the name passes the privacy check. Only desktop Plane shows the branch or worktree number. Muted reminders stay silent when you turn desktop Voice back on.

Double-click the sky in live Plane to bring up a Git changes balloon. Click it within 12 seconds. **main · 2 worktrees** shows the current branch and counts the main checkout and linked worktrees, including detached ones. Long names are shortened. A detached checkout says **detached**. The next line counts uncommitted changes in the current checkout only. For example, **3 files +120 −45 · 2 new** means three tracked files changed and two files are untracked. With **Tool labels** on, the balloon also shows the last edit label seen in Plane. The camera stays where you turned it. From far away it returns to the plane, so you can read the balloon. Press **R** to reset it yourself.

In live Plane, click a commit balloon on desktop or tap it on [iPhone](iphone.md#pop-a-commit-balloon) to pop it with confetti and a short sound. This clears only that marker on that device. Leave it alone and the plane celebrates as it passes, then the balloon stays in the sky.

With an eligible session open, Plane shows balloons for new commits across all worktrees of the same local Git repository, including detached worktrees. Kart shows cups and Voyage shows planets. The viewer checks Git about every two seconds and shows up to three effects per advancing worktree per scan. Each worktree starts at the commit seen on discovery or branch switch. Amendments and fast-forwards to an already observed worktree tip add no balloons. Git is optional.

Narration, session counts, replay and usage span worktrees too.

## Local headlines

By default, PeekPal shows progress and final answers directly from local Codex and Claude Code sessions. With a model selected, PeekPal asks for one conversational sentence about the latest action or result, such as “All twelve tests passed!” Routine updates should sound calm, and any uncertainty or unresolved problem should stay in the headline. The previous headline and topics help the model match ongoing work. Up to four labels show recent topics, including work that may already be finished. The first headline can appear before any topics exist. In Plane, sending a message leaves the current headline and topics visible until the next update.

Open **Settings → Headlines**. **Agent messages** shows original updates and makes no model requests. To shorten them, choose a chat model under **Headline source**. The menu beside the view picker controls the same choice. Choose **Agent messages** in either menu to stop. [Compare local models](llm-tuning.md) if summaries fall behind or lose important details.

In Plane, tap a generated headline or topic to read the filtered agent message (up to 300 characters). Tap again to return. Each new update starts with its headline. Saved headlines have no original message to show. This works in desktop replay and in live views on desktop, iPhone and the web. The computer sends the excerpt with the live headline to paired phones and updated relays. Tapping changes only your own view and leaves voice playback alone.

| Local server | Base URL | API key |
|---|---|---|
| Ollama (default) | `http://127.0.0.1:11434/v1` | Leave blank |
| Magnitude | `http://127.0.0.1:10100/inference/v1` | Leave blank |

For Magnitude, change the port to `10100` and click **Apply and check**. PeekPal fills in `/inference/v1`. Changing the port back to `11434` restores Ollama’s path. Applying a new URL or key cancels pending summaries and returns to **Agent messages**. Pick a model on the new server to start.

Use a trusted server on this computer. PeekPal accepts HTTP on `127.0.0.1` or `localhost` with an explicit port and a base path ending in `/v1`. It follows no redirects. The server needs Chat Completions with JSON schema output. At the default Ollama address PeekPal also checks `/api/tags` and `/api/show` for local chat support and requests a 10-minute keep-alive. Other addresses use `/models` to list and recheck models. A local proxy can forward data elsewhere. Only choose a server and model you trust to process the excerpts locally. The server controls context size. If long updates get cut off, try a 16K context on the server.

PeekPal remembers the URL and model together in `~/.peekpal/skills/` for every project. The optional API key goes in the authorization header and stays in memory for this window. Enter it again after restarting if the server requires one. Editing the URL clears the key field. With a model selected, a new window restores the saved story after checking project and account ownership, even when the server is offline. When you open a window or select an Ollama model, PeekPal checks that the model is installed locally and supports chat, then asks Ollama to load it without sending any conversation. Other servers receive no startup requests. Opening the menu checks the installed models. Each new agent update triggers a model check before PeekPal sends excerpts.

For a fresh window, `npx "github:yysun/peekpal#semver:*" voyage --ollama` requests `gemma4:e4b` for that window only, in every project it follows. Reopening a window keeps its current selection. If the list is empty, start the local server with a chat model installed and reopen the menu. PeekPal never downloads models.

With local stories enabled, Godot sends recent user requests, progress, final answers, session state, activity counts and the previous on-screen story to the selected local server. PeekPal doesn’t read the project README or add a project description. Chat excerpts can still include private information, including file contents quoted in conversation. Use a trusted local model. Stories read Codex and Claude Code chats of this project and its linked worktrees, with the same rules as live activity. Tool inputs and outputs, private reasoning and subagents stay out.

PeekPal sends [summary instructions](../app/common/local-update.md) and marks the agent message that triggered each request. In Live, messages already present at startup, including those in unfinished turns, provide context only. [Replay](#replay) can summarize older updates as you watch. Each new agent progress message and final answer gets its own request, with no timer. If the server is busy, messages wait in order. All four views show headlines in order, including repeats. Each view finishes its animation and leaves time to read before showing the next headline. Switching views keeps your place. Live headlines wait during replay. Switching models or losing access clears pending work. Your messages give the model context. Tool activity alone cannot start generation.

With **Your messages → Echo**, the selected model can acknowledge a request in the headline language, for example “Roger. You want the logs checked without deploying.” This confirms what PeekPal heard. The agent may not have started. Switching to **On** or **Off** stops an acknowledgment in progress. Without a model, Echo stays silent and hides the original.

Echo sends the model one separate request containing the filtered message, up to 2,048 characters. It skips longer messages, pasted blocks, sensitive messages and ambiguous requests from competing chats. Quick follow-ups in one chat each keep their place alongside agent replies. Typing `stop`, `/stop` or `停止` cancels pending Echo requests. An invalid or timed-out acknowledgment skips only its own turn in the queue. Before each Echo, PeekPal checks that Ollama is ready, allowing up to 45 seconds for loading after idle. Once ready, the acknowledgment has eight seconds. Other servers keep the eight-second limit. Echo leaves topics, saved stories and replay unchanged. Agent summaries still use recent requests as context in all three modes.

Each accepted live headline replaces one private JSON file in `~/.peekpal/skills/`. Its name hashes the physical workspace path and the Codex account and user IDs, or the path alone when there is no Codex account. The file contains a version, a headline and up to four topics in plain text. PeekPal ignores project descriptions in older files and drops them on the next save. It can contain sensitive project details. Prompts and session logs are excluded.

When you select a model, PeekPal restores the JSON story once. If it is missing or unusable, the story starts fresh. **Agent messages** skips the file and leaves it in place. To forget a saved story, close the viewer and delete its JSON file.

A meaningful update changes up to two workstreams. Four stay on screen across turns. For each one, the model says which topic on screen it continues, or that it is new. A continued topic changes in its place. A fifth takes the place of the one that has not changed for longest, and the others stay where they are. Living Type shows what changed in white and follow-ups in amber. Each follow-up can span three lines. Only the text that changes animates again. Plane dims the topics an update left alone and sends light across the ones it changed. A new topic also has a larger star. Other views show the short topic labels. Model summaries can be inaccurate. Routine updates refresh the headline and leave the four topics unchanged. In Live, a failed request leaves the previous display in place. The headline has one source. When a model is selected, it supplies the headline. When an agent’s answer ends with a question to you, the headline is that question, word for word, until a later story replaces it. With **Agent messages** it is what your agents say, as they say it. With no saved story, the headline starts empty. With [Your messages](#your-messages-on-screen) set to On, the start of your request can take its place. The topics stay. Changing models starts again from saved history. Losing access or withdrawing sessions clears the current story. Token figures in both Live and Replay refer to Claude Code and Codex activity.

PeekPal asks every model to report one fact while preserving its timing and conditions. For Chinese headlines, the prompt includes three examples of how to translate technical phrases.

In Live, the model writes in the language of your latest message. To always read English or Chinese, whatever language the chats use, pick it under **Language** on the Messages page of [Settings](#settings). It holds for all projects and starts with the next update. The topics on screen stay. Each one changes language when the model next updates it. In Live, an agent’s question keeps its own language. **Agent messages** always preserves the original language.

![Headlines with gemma4:e4b selected as the source](headlines-settings.png)

### Free the GPU for Ollama

On a Mac, minimize the PeekPal window with **⌘M** when you want more GPU capacity for Ollama or other work. The animation stops drawing while PeekPal keeps running in the background. Don't quit PeekPal or let the Mac sleep if you're sharing to a phone or browser. The padlock is out of sight while minimized, so close other PeekPal windows and [lock the project](#follow-projects) first if you want to share only that one. Qwen speech still uses the GPU, even with Mac playback off if a phone or browser is listening. To avoid that, set **Engine** to **Kokoro** under **Settings → Voice**. It runs on the CPU and still reaches phones and browsers.

### Spoken headlines

In **Settings → Voice**, turn on **Play on this Mac** or **Play on this PC** to hear the next headline. Voice starts off. After updating from 4.2.0 or earlier, turn it on again if you want to hear headlines. PeekPal generates speech only when a viewer requests it. Other people nearby may hear project details.

**Tell chats apart by ear.** With System, Kokoro or Qwen, each new chat gets an unused voice when it first speaks. Once every voice has had a turn, PeekPal chooses the idle speaker you heard least recently. A chat keeps its speaker until another chat takes that voice. After 15 minutes of inactivity, a quiet plane releases its voice unless it still has an open question or a pending headline. Chats share a voice only when all the voices are busy. Live headlines omit session numbers. The rotation continues across automatic project switches and starts over when you restart the viewer.

Each of these engines starts with your preferred voice. Changing your preference gives that voice priority for the next new chat, while still favoring unused voices and avoiding an immediate repeat when another idle speaker is available. Qwen uses one list for both languages, starting with the preference for the first spoken headline’s language. Kokoro and System rotate English and Mandarin separately. With System, **Automatic** skips Cantonese voices unless you select one yourself. Samples and replay use your current preference and leave the rotation alone.

Both agent messages and generated summaries use the voice of the chat they describe. Headlines containing Han characters use the Chinese voice or dialect, including lines with English names. Other headlines use the English setting.

**One queue per window.** With desktop voice on, an unlocked window reads new agent updates from all eligible projects, including replies that arrive after you switch away. Other projects’ updates play locally without changing the headline, saved story, replay or remote feed. With a headline model selected, each gets a separate request containing just the filtered agent update. Locking cancels other projects’ pending requests and speech. It cannot recall text already sent. Unlocking resumes with fresh updates.

Each line is requested when it reaches the front of the queue. Your messages, agent updates, questions and commit reminders play in order. After speech ends, PeekPal waits at least 700 milliseconds before the next headline. Silent headlines still get time to display. A voice that gives no sound for 12 seconds stops holding up the queue. Voice has its own volume, independent of **Sound → Main**. Restored stories stay silent.

**Play on this PC** or **Play on this Mac** and **Volume** affect only this computer. Even with local playback muted, Qwen, Kokoro and CosyVoice Wu can send the same chat voices to a [paired iPhone over Wi-Fi or Relay](iphone.md#listen-on-the-phone) or to a [browser requesting voice through the relay](../web/README.md#audio). Each viewer controls its own playback. The system voice and replay narration stay on the computer.

![Voice settings with Play on this Mac off, Volume dimmed and voice choices available](voice-settings.png)

**System** is the voice that comes with your computer. It needs no setup and starts at once. **Kokoro**, **Qwen** and [CosyVoice Wu](#cosyvoice-wu) need a separate setup. [Kokoro](#kokoro) uses the CPU. [Windows Qwen](#windows-qwen) can use a compatible NVIDIA GPU. On macOS, Qwen needs Apple silicon and about 2.5 GB of memory while it reads. PeekPal uses Kokoro when it is installed and the system voice when it is not. **Engine** on the Voice page lets you pick another one, and lists the English and Mandarin voices installed on your computer. Picking one reads a short sample. **Automatic** uses the best quality installed. You can download more natural voices in the accessibility settings of macOS. Restart PeekPal to see them. Without a system voice for a language, its headlines stay silent. Kokoro offers 28 English and 100 numbered Mandarin voices. Qwen offers 9 voices that speak both languages. Each engine remembers your choices. If no engine is available, PeekPal hides the Voice page.

On Windows and Mac, local voice servers buffer speech before playback. Faster voices can start sooner. Uneven speech gets a longer buffer. Relay keeps its usual buffer even when Qwen starts early on the desktop. It keeps up to five overlapping half-second chunks to cover network delays. Short completed lines can play immediately. [Compare Faster playback on your computer](tts-tuning.md) if you hear pauses or want to shorten the wait.

The first request or voice sample starts a local server. With local playback on, PeekPal can preload Qwen. Mac windows share each engine over a private socket. Windows uses local pipes and shares each engine with Python 3.12.4 or later. Neither needs a network port. Headlines stay out of process arguments, logs and files. On both desktops, the first headline waits for the voice to load. A line queued behind another window waits up to 90 seconds for its turn. If loading stalls for two minutes or synthesis stops producing audio for a minute, the voice server exits so the viewer can restart it. A voice that keeps failing gives way to another one until you restart PeekPal.

#### CosyVoice Wu

To hear Chinese headlines in Shanghai dialect, select **Settings → Voice → Engine → CosyVoice Wu**, turn on local playback and choose **Chinese dialect → Shanghainese (上海话)** for a sample. Shanghainese is the default for new installations. Existing users keep their chosen dialect. English stays in English. With Shanghainese selected, PeekPal asks the headline model to write Chinese headlines and Echo in spoken Shanghai dialect, even when local playback is off. The wording depends on the model. **Settings → Messages → Language → Chinese** requests Chinese summaries even for English chats. **Automatic** follows the message language. Direct messages, agent questions and quotes keep their original wording.

PeekPal uses [CosyVoice2-Wu-SFT](https://huggingface.co/ASLP-lab/WenetSpeech-Wu-Speech-Generation). Under `~/.local/share/peekpal/`, keep the shared Python environment at `cosyvoice3/venv/` and the [CosyVoice source](https://github.com/FunAudioLLM/CosyVoice) with Matcha-TTS and its bundled Mandarin recording at `cosyvoice3/src/`. The old v3 model weights are optional. Put the [WenetSpeech-Wu repository](https://github.com/ASLP-lab/WenetSpeech-Wu-Repo) in `cosyvoice2-wu/src/` for its Shanghai reference recording. Copy the model package’s CosyVoice2 files to `cosyvoice2-wu/model/`, using `CosyVoice2-Wu-SFT/SFT.pt` as `llm.pt` in place of the base checkpoint. Restart PeekPal after setup. The worker uses CUDA when available and otherwise runs on CPU. Leave several GB of GPU memory free for speech. If the installation shares PyTorch with Qwen, keep Qwen’s Python environment installed. Its speech server can be off.

#### Kokoro

On Windows or Mac, create a Python 3.12 virtual environment at `~/.local/share/peekpal/kokoro/venv` with `sherpa-onnx==2.0.4` and `numpy==2.5.5`. Extract the [sherpa-onnx Kokoro INT8 packages](https://k2-fsa.github.io/sherpa/onnx/tts/pretrained_models/kokoro.html) alongside the environment. Name the extracted `kokoro-int8-multi-lang-v1_1` folder `model` and the `kokoro-int8-multi-lang-v1_0` folder `english`. Restart PeekPal and choose **Settings → Voice → Engine → Kokoro**. Try an English and a Mandarin voice. Kokoro spells out unfamiliar words.

On Windows, these PowerShell commands prepare the environment before you extract the two packages. Use a separate folder from Qwen.

```powershell
$kokoro = "$HOME/.local/share/peekpal/kokoro"
python -m venv "$kokoro/venv"
& "$kokoro/venv/Scripts/python.exe" -m pip install "sherpa-onnx==2.0.4" "numpy==2.5.5"
```

Check that `english/model.int8.onnx` and `model/model.int8.onnx` sit directly under the Kokoro folder with their respective voice files and lexicons.

#### Windows Qwen

Qwen TTS on Windows is in preview. Windows prefers **Qwen 1.7B CustomVoice on CUDA** when installed. Use an NVIDIA GPU with BF16 support and a CUDA 12.8 compatible driver. Allow roughly 5 GB of free GPU memory for the model, plus headroom for other apps. Choose **System** for Windows voices.

With Python 3.12.4 or later, windows using the same Qwen installation share one local voice server. It stays loaded across project switches and exits about 15 seconds after the last window disconnects. Earlier Python versions load a separate model per window.

On Windows, select **Qwen** in **Settings → Voice** and turn on **Faster playback** to start the next line sooner. It’s off by default. Leave it off if you prefer steadier speech, since a sudden increase in GPU use can cause pauses.

With Faster playback on, Qwen checks whether it can start with 0.96 or 1.92 seconds of audio. After a slow line, it uses the usual buffer until a complete line arrives comfortably faster than it plays. Relay keeps its usual timing.

For a new installation, run these commands once in PowerShell with Python 3.12. Allow several GB for PyTorch and its dependencies plus about 4.5 GB for 1.7B. For CPU only, replace `cu128` with `cpu` and skip the 1.7B download.

```powershell
$q = Join-Path $HOME '.local/share/peekpal/qwen'
py -3.12 -m venv "$q/venv"
$python = "$q/venv/Scripts/python.exe"
& $python -m pip install --index-url https://download.pytorch.org/whl/cu128 torch==2.8.0 torchaudio==2.8.0
& $python -m pip install qwen-tts==0.1.1 transformers==4.57.3 'numpy<2.4'
```

**Install 1.7B on CUDA.** If you already have a CUDA installation, run only this block. It keeps your existing model.

```powershell
$q = Join-Path $HOME '.local/share/peekpal/qwen'
& "$q/venv/Scripts/python.exe" -c "from huggingface_hub import snapshot_download; import sys; snapshot_download('Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice', revision='0c0e3051f131929182e2c023b9537f8b1c68adfe', local_dir=sys.argv[1])" "$q/model-1.7b"
```

**Switch back to 0.6B.** Close PeekPal. In `~/.local/share/peekpal/qwen`, rename `model-1.7b` to `model-1.7b.off` and reopen PeekPal. To restore 1.7B, close PeekPal and rename the folder back. If you don't have the original `model` folder, install 0.6B first (about 2.5 GB).

```powershell
$q = Join-Path $HOME '.local/share/peekpal/qwen'
$python = "$q/venv/Scripts/python.exe"
& $python -c "from huggingface_hub import snapshot_download; import sys; snapshot_download('Qwen/Qwen3-TTS-12Hz-0.6B-CustomVoice', revision='85e237c12c027371202489a0ec509ded67b5e4b5', local_dir=sys.argv[1])" "$q/model"
```

**Optional CPU playback.** To convert 0.6B to OpenVINO, run this once from the repository root. Allow about 3 GB extra.

```powershell
& "$HOME/.local/share/peekpal/qwen/venv/Scripts/python.exe" -I app/scripts/qwen_openvino.py
```

With 1.7B enabled, PeekPal uses the installed OpenVINO model as a fallback if CUDA fails. With 1.7B disabled, it prefers OpenVINO and falls back to 0.6B on CUDA. If playback already started, the fallback takes effect on the next message to avoid repeating speech. To use 0.6B on CUDA directly, close PeekPal and rename `openvino` to `openvino.off` as well.

Run `npm ci` once in the PeekPal clone. Close any older viewer for the folder you want to watch. From that folder run `node "$HOME/Projects/peekpal/app/scripts/live.mjs"` (adjust the clone path if needed). In **Settings → Voice**, select **Qwen**, turn on **Play on this PC**, and choose a different voice to hear a sample. People nearby may hear project details. The settings are shared across projects.

For the offline integration test in the clone, set `$env:PEEKPAL_TEST_QWEN = "1"` and run `node --test tests/qwen-windows.test.mjs`. It checks 24 kHz English and Mandarin playback, cancellation and worker shutdown with a headless audio driver.

### Qwen TTS

On a Mac with Apple silicon, install the voice engine and model locally.

1. Create a Python 3.12 virtual environment at `~/.local/share/peekpal/qwen/venv` and install `mlx-audio[tts]==0.6.13` in it.
2. Download all files from the linked revision of [mlx-community/Qwen3-TTS-12Hz-0.6B-CustomVoice-8bit](https://huggingface.co/mlx-community/Qwen3-TTS-12Hz-0.6B-CustomVoice-8bit/tree/049ef77fe8816b536193c0c25f9a214d17921282) (about 2 GB) into `~/.local/share/peekpal/qwen/model`. Keep the `speech_tokenizer` folder inside `model`.
3. Restart PeekPal. In **Settings → Voice**, turn on **Play on this Mac** and set **Engine** to **Qwen**.
4. Choose a voice under **English** or **Mandarin** to hear a sample. The first sample can take a few seconds while the model loads.

**Faster playback** in **Settings → Voice** is off by default. Turn it on to let the next local Qwen line start after three 0.4-second batches. PeekPal needs all three within 1.08 seconds of the request and the third within 0.36 seconds of the second. A sudden increase in GPU use can still cause pauses. After a slow line, PeekPal waits for a full line to arrive comfortably faster than it plays before trying again. When an iPhone or Relay listener is already receiving the headline, PeekPal keeps the usual timing.

## Setup

### From a terminal

Install [Node.js](https://nodejs.org/) 22 or later and [Git](https://git-scm.com/). Run this command in the folder you want to watch.

```sh
npx "github:yysun/peekpal#semver:*"
```

On first use, approve the download when prompted. npm caches PeekPal outside your project. [GodotPal](https://github.com/yysun/godotpal) shares a verified Godot 4.8 installation with GitPal and can reuse an older PeekPal download. PeekPal runs from its own copy so clearing npm’s cache won’t interrupt open windows.

PeekPal opens one window per workspace. Run the same command again to focus it. If the unlocked window has followed another project, it returns to the folder you launched it from. Close and reopen the window to load a new version.

The part after `#` picks the newest release. Keep the quotes, as shells give `*` and `#` a meaning of their own. Without that part, npx runs the latest development code from `main`, which may be unfinished. To stay on one version, name its tag, as in `npx "github:yysun/peekpal#7.0.0"`. The command is available starting with 2.0.0. PeekPal is not published on npm, so `npx peekpal` does not run it.

**Interactive Codex CLI.** Until CLI support ships, close any PeekPal window for this project and run `npx github:yysun/peekpal` in the project folder each time. The setup skill and shortcuts still launch the latest release.

When you open a new window, the terminal shows progress as PeekPal checks Godot, downloads it if needed and loads graphics. You can use the viewer as soon as it draws. If Ollama or Qwen is still starting, the status bar shows which one.

On a Mac, GodotPal keeps its runtime separate from the editor in Applications. If needed, it downloads the official Mac build into `~/Library/Caches/Pal/runtimes/godot/`, checks the release checksum and validates the signature and Gatekeeper assessment. A failed download can be retried. PeekPal does not redistribute Godot. See [Godot’s license and notices](https://godotengine.org/license/).

### Clear cached desktop builds

All projects share one copy of each PeekPal build (about 38 MB per build). Old copies stay on disk until you remove them.

1. Wait for any launches to finish, then close every PeekPal viewer across all projects. Keep them closed until you finish.
2. On Mac, use Finder’s **Go to Folder** to open `~/Library/Caches/PeekPal/apps`. On Windows, paste `%LOCALAPPDATA%\PeekPal\apps` into File Explorer’s address bar.
3. Delete only the contents of `apps`. PeekPal recreates the build it needs on the next launch. Your settings, history and shared Godot installation stay intact.

### Windows x64

PeekPal supports Windows 11 x64. Windows 10 x64 remains in preview. Run the [same command](#from-a-terminal) in the selected project. No separate Godot installation is needed.

Use physical local folders for your project, agent homes and history. WSL, network shares and junctions are unsupported. Use the standard system or per-user Git for Windows install for commit effects. The usual view arguments and --ollama work with either agent.

When a download is needed, GodotPal fetches the official Windows Godot 4.8 archive, checks SHA-512 and verifies the executable with SHA-256 for each new window. The engine lives under %LOCALAPPDATA%\Pal\runtimes\godot. PeekPal builds the file helper with the Windows .NET Framework compiler under %LOCALAPPDATA%\PeekPal. No separate SDK is needed. If a policy blocks local executables, contact your administrator. Close all apps using GodotPal before clearing shared caches. Saved settings and stories stay in the separate history folder.

## What you see

The top right shows usage for the displayed turn during live activity and replay. The token count includes cached input and output. Thinking tokens are already included in output. The dollar figure estimates API-equivalent cost using [PeekPal’s rate table](../app/common/rates.json). Your subscription bill is separate. Unknown models show “cost unavailable”.

On the globe, country names appear in light gold. Large cities get labels first. A city gets a dot only when its name is visible. In live Plane, **Over Canada** identifies the country under the lead plane. **Flying home to Montreal** is the destination and can appear alongside it. The label changes after two matching samples and disappears over water. The lookup runs offline using [Natural Earth country boundaries](https://www.naturalearthdata.com/downloads/110m-cultural-vectors/110m-admin-0-countries/) and the globe’s hand-drawn coastlines. Some islands and coastal areas have no label.

The live footer shows the genre and track name when background music is audible, for example **♪ Orchestral · Reverie**. In Plane, up to eight planes fly at once. Extra turns wait for a free plane while the viewer continues monitoring their events. When a tool fails, **!!!** appears one mark at a time above the plane. A crosswind from either side lifts the wing as the third mark appears. The plane dips, then banks back onto its route. Failures during the same gust share one warning. Turn starts and edits trigger a wing waggle. The first successful command triggers a barrel roll. A turn that finishes after a minute or more ends in a loop, unless it leaves a question open. The camera stays on course.

The trails from a plane’s wing tips show how its turn stands. What just happened shows as a word above the plane, such as **command**, **read** or **helper**. The same word again counts up, as in **command ×4**. The plane you follow names every tool. The others name only commands and helpers.

| Wing trail | The turn |
| --- | --- |
| The plane’s own color, solid | Works |
| The plane’s own color, dashed | Waits for a helper |
| Yellow | Has an open question for you |
| Red for 5 seconds | Stopped on an error or a usage limit |
| None | Is over |

Working trails stay at full brightness for the first half of their length, then fade toward the tips. Each plane shuffles 12 bright colors and uses one per stunt on both wings. It uses every color once before reshuffling. The first color after a shuffle always differs from the last one. Waggles keep the plane’s color. Helper dashes, questions and errors take priority during stunts. Stunts and airshows leave long, bright arcs that shorten over one second if work continues. Idle cruise clears both trails immediately. Stunts, airshows and manual dives on iPhone can leave trails even without a task. An open question outranks the other states.

Sessions in the workspace and in the same folder of every linked worktree count toward its feed. Aliases resolving to one of those folders qualify. Subfolders and separate clones stay out. A worktree that is removed while the window is open keeps its chats there until the window closes or moves to another folder. The viewer scans local session headers, then reads matching top-level Codex logs under `$CODEX_HOME/sessions` or `~/.codex/sessions`. It accepts Codex Desktop and, in the development version, interactive Codex CLI sessions (verified with 0.178.0). Both the account ID and user ID must be present. It skips `codex exec`, hosted chats, subagents, other automation and archived files. Chats from two Codex accounts changed within a day, in any of those folders, pause Codex and clear playback. Claude Code chats continue. Chats of an account used earlier stay out. A home without chats yet waits for the first one. An unreadable folder requires checking permissions.

For Claude Code, it reads the main chats of the last week that were started in one of those folders, under `$CLAUDE_CONFIG_DIR/projects` or `~/.claude/projects`. Automatic switching checks the first main working directory, even when the opening message contains a screenshot. Keep that log entry within 4 MiB. If PeekPal cannot verify the project, open it directly in the project folder. As in the CLI, a turn counts if it began in one of them or below it, because Claude's folder moves with every `cd`. A chat that moves to another worktree of the repository stays the same chat. Any other nested Git checkout counts as its own workspace. Subagents are skipped, and so are chats started in another project that moved here later.

While Codex waits for a helper, the line says “working with a helper” too. The status line follows Claude’s helpers through the main chat. While a helper works in the background, the turn stays open and the line says “working with a helper”, even after Claude has ended its reply. The turn finishes once the last helper has reported and Claude has answered. A new message from you ends the turn at once, and the helper then keeps the next one open. If a helper never reports, the turn leaves the line after 15 quiet minutes. Commands that Claude leaves running in the background don’t count, since a development server never ends. A turn that ran into a usage limit says “hit its usage limit”. Codex waits for its subagents by itself, and its log doesn’t name a usage limit. PeekPal can’t tell a permission prompt from a running tool.

With **Agent messages**, PeekPal shows the first 300 characters of each agent update or final answer as soon as it appears in the log. Living Type highlights a short opening sentence and shows the rest in lighter text below. A long opening sentence stays with the rest of the update in one paragraph. When several arrive together, each stays long enough to read. The sentence Claude Code puts above its step list counts as one, unless the same reply already has text. Claude Code stores many of its longer updates among its thinking, in a shortened form. PeekPal shows those that are marked as narration. Its real reasoning stays out, and so does anything without that mark. When you write to Claude while it works and it replies at once, that reply becomes a headline too. Claude Code only logs it when Claude’s next step starts, so it can show a minute or two late. **Quotes, file names, paths and commands in it show on screen.** Only text that looks like a password, key, token or email address, or that repeats a prompt or tool output word for word, is held back. This filter cannot guarantee secrecy. A turn without commentary still shows tool activity. In Plane, light crosses the headline each time an agent sends a message. This works with either headline source. PeekPal omits raw tool outputs from headlines. Plane shows short event names by default. Detailed [tool labels](#your-messages-on-screen) start off.

When Claude’s app keeps a plan, every view shows the current step under the activity, such as “step 2 of 6”. Codex logs no plan. Labels and steps follow the same rule for held-back text. A turn that was quiet for 15 minutes before launch appears once it continues. PeekPal keeps filtered replay events in memory, and the unfiltered messages of the last day so that a story can start at any time. They leave memory only when you select a model. It writes diagnostic counts and event types to its cache.

### Questions in Plane

When Codex Desktop or Claude Code opens a question form, **? → ?? → ???** appears in gold above its plane. One smaller **?** keeps pulsing there, even when another plane speaks or takes the lead. Codex can keep working or finish its turn while the question stays open. Claude waits for its form. In every live desktop view, the status line keeps showing active work. A second line names the chat provider that needs an answer or counts the chats with open questions. When no other work is running, the status says “waiting for you”.

The latest interruption, early stop or usage limit stays visible for 90 seconds in the same project, even if you switch views or another chat finishes successfully. A newer stop replaces it.

- **Answer in the form** to clear the questions you answered. The mark stays until you answer or cancel the remaining questions.
- **Send a message in the same chat** to clear the mark for that chat. Any message counts, even with previews off. PeekPal doesn’t interpret your words. Other chats keep their marks.

Only question forms trigger the animation. The mark works without a model and follows **Event messages**. The plane’s yellow trail stays either way. It has no timeout while you watch. At launch, PeekPal skips questions from completed turns if they were asked more than 15 minutes ago.

## Settings

Press **Escape** in live view, or click the gear at the bottom right. All projects on this computer share preferences, Relay and iPhone pairing. The Codex toolbar shortcut applies only to the selected project. **Escape** closes the screen. During a replay, **Escape** returns to live first.

| Page | What it has |
| --- | --- |
| Home | Search the offline city list or filter by region. The default is your system time zone’s main city. To restore it, clear the search, choose **All** and select **Default** at the top. |
| Sound | Turn off **Play on this Mac** or **Play on this PC** to mute music and effects. **Main**, **Music** and **Sound effects** stay visible but dim until playback is on. **−** and **+** adjust Main. |
| Headlines | **Headline source** selects **Agent messages** or a [local model](#local-headlines). Set the server URL and optional key here. **Language** applies to summaries. |
| Voice | **Play on this Mac** or **Play on this PC** turns [narration](#spoken-headlines) on or off here. **Engine** picks Kokoro, System, Qwen or CosyVoice Wu. CosyVoice Wu offers **Chinese dialect** for all chats. **English** and **Mandarin** set the starting voices for [each rotation](#spoken-headlines) and replay. Turning off **Play on this Mac** dims **Volume** and silences samples. You can still change the engine and voices for all projects. |
| Messages | **Your messages**: On, Echo or Off. **Tool labels** and **Event messages**: On or Off. See [Your messages on screen](#your-messages-on-screen). |
| Relay | [Ask Codex to connect your private Site](../web/relay/SITES.md). **Sites live** confirms sharing, even without viewers. **Stop** keeps the connection paused across restarts until **Start**. **Advanced → Forget** removes saved access and opens an empty field for an optional replacement URL. |
| Controls | The keys and mouse actions of the current view and of replay. |
| Shortcuts | [Add PeekPal](#launch-shortcuts) to the Codex toolbar, Claude Code or the desktop. **Reset to defaults** leaves shortcuts in place. |

PeekPal saves what you changed in `~/.peekpal/skills/settings.json`, including the name of a city you picked. It never saves your device's location. **Reset to defaults** clears it all.

For each project it also saves whether Claude Code or Codex started work last, so that the first plane has the right color when you open Plane again. Each plane keeps its color. When the other agent starts work, its plane flies in alongside the lead. The camera follows it once the previous lead is idle. Headlines alone leave the formation unchanged.

## Fly home

Press **H** in live Plane to fly to the city shown in [Settings → Home](#settings). An amber ring and house mark home. Other city names dim during the flight while their dots stay bright. The formation finishes any current stunt, then performs a 3.6-second **Victory Roll**. At the top of the roll, the planes ease into the turn toward home. The camera turns toward home at once and keeps it in the middle of the screen. A city beyond the horizon comes up there. As the planes start to circle, it glows under two bursts of fireworks and a soft chime. A view you turned yourself stays as it is. The planes circle once and fly on. An airshow already in progress continues without the extra roll. The far side of the globe takes about 40 seconds. Press **H** again to cancel the trip. A roll already in progress finishes smoothly. Replay also ends the flight.

PeekPal never requests device location. If you haven’t picked a city and your time zone has none, as with UTC, **H** prompts you to pick one and the planes stay on course.

## Idle flight

With nothing happening, the planes stay in slow free flight and the camera stays behind them. Zoom out to see the whole Earth and press **R** to return. New work also brings the camera back from there. Only **H** takes the planes home.

## Replay

Use **1**, **2**, **3** or the bottom controls for the last hour, day or week. **Space** pauses or resumes. Drag the slider to seek. **Escape** or **Live** returns to current activity. Live monitoring continues while replay is open.

Replay follows **Settings → Headlines**. With **Agent messages**, you see the original filtered progress. With a model selected, replay sends it one filtered agent update at a time, up to 300 characters, as you reach it. These requests exclude your prompts, tool activity and the live story. **Automatic** follows the language of the agent update. You can also choose English or Chinese.

Playback waits for each headline. If the model fails or returns an unsafe headline, replay marks it unavailable and continues. Seeking skips intervening updates. Switching views or going back to a line reuses its headline during the same replay. Returning to **Live** cancels the pending replay request and discards the replay headlines. The saved story and topics stay with Live.

With speech enabled, replay reads the displayed headline and waits for the voice to finish. Space pauses the voice too. To skip the wait, turn off local playback under **Settings → Voice**.

Replay uses local event timestamps, up to 5,000 recent events per session and up to 900 per playback. A partial replay is marked. No previous-visit tracking or automatic playback.

## Your messages on screen

All four desktop views use gold headlines for your messages. An agent reply waits its turn even if it arrives while Echo is generating. Plane shows short event names such as “read” by default. File names and command details in tool labels are off by default.

**Keep this in mind when you share your screen.** Open [Settings](#settings) and choose **Messages**. Language changes apply to the next update. Turning a message type off also clears it from the screen. The agents' own headlines always show.

| Control | Choices | At first |
| --- | --- | --- |
| **Language** | **Automatic** follows your message language. **English** or **Chinese** sets the language for both Echo and agent headlines. | Automatic |
| **Your messages** | **On** shows and reads the filtered original preview. **Echo** shows and reads a model acknowledgment. **Off** hides and silences both. | On |
| **Tool labels** | **On** shows the current step or file, in every view but Kart. | Off |
| **Event messages** | **On** shows words such as "edit", "command ×4", "!!!" and the pulsing "?" in Plane, "command failed" in Kart and "3 files +40 −12". **Off** hides the words and keeps the trails, gusts, cubes and balloons. Voyage has no such words. | On |

![Messages with Language above Your messages](messages-settings.png)

An older **Cue** preference is treated as **Off**. To decide before the window opens, launch with `PEEKPAL_SHOW_MESSAGES=0` for Off without tool labels, or `=1` for your messages and tool labels both on. It overrides Your messages and Tool labels in that window. Event messages keep their setting.

- **On** shares up to about 160 characters of your request as a live headline. **Echo** shares the acknowledgment instead. Paired iPhones and Relay viewers can see these headlines even with Voice off. With Qwen, Kokoro or CosyVoice Wu they can listen even when desktop Voice is muted.
- **A tool** shows a short label when its log has one, up to 60 letters: Claude Code’s description of the step, a file name or a search, and for Codex the file name or the first line of the command. Plane has it under the plane, Voyage under the ship and Living Type below the headline. Connector tools have no label.

**On** and **Echo** accept short replies, even a single character. Likely PINs and verification codes, pasted blocks and messages that look like they hold a password, key, token or email address are filtered. The filter cannot guarantee secrecy. A headline can remain on the relay or in phone notifications. Choose **Off** before sensitive work.

## Development

Run `npm ci` in the repository root to install GodotPal before launching from source or running tests.

On Windows run `node --test tests/windows.test.mjs` to launch a real window using disposable homes. The Windows tests also cover development restarts and the four headless views. The demo instructions below target macOS. All of them find or download Godot as the launcher does. Set `GODOT` to use another copy.

Run `npm run demo` to watch the two-story Plane demo. It uses sample chats and a temporary Git project. The plane performs a vertical loop with the commit confetti. The demo closes after 20 seconds.

Run `npm run test:e2e` to check Plane, Voyage, Kart and Living Type headlessly. Each view gets a fresh project and session. The test checks a failed command, a successful retry, a one-line commit and turn completion. It exits automatically and reports failures by view. Neither command needs a model.

Edit [app](../app) directly. It is the source and the release, with no build step.

To edit with restart on save, run `npm run dev:godot` from the repo root. It opens a temporary copy of the app. The project defaults to the directory you run the command from. To watch another project, run `npm run dev:godot -- --project "../My Project"`. Relative paths start from the same directory.

When you save a source file, the development window reopens on the project it was following, including the folder Codex creates for a chat outside a repository. It keeps the view you picked in the menu and the padlock setting. New updates can appear and play aloud without another message from you. Stopping the development command clears that temporary project selection.

On macOS and Windows, the development watcher reuses imported assets across script edits and later launches. Changing an asset, project settings or Godot version triggers a fresh import. To force one, close the watcher and clear `~/Library/Caches/PeekPal/dev` or `%LOCALAPPDATA%\PeekPal\dev`.

Plane ships its land mesh in `app/plane/terrain.res`. After changing terrain shapes, heights or colors, run `node tests/bake-terrain.mjs` with Godot 4.8 and commit the updated mesh with the source.

Kart ships two self-contained scenes alongside the original GLBs. After editing the models or their color map, run `node tests/bake-karts.mjs` with Godot 4.8 and commit both `.scn` files. Voyage reads its JPEGs directly.

Run the checks with:

```sh
npm test
```

It runs only the tests that your changed files need, including the web and end-to-end ones. Add `-- --list` to see the choice first, or `-- --since 5.1.0` to cover everything since a tag. The table in [tests/run.mjs](../tests/run.mjs) maps each kind of change to its tests. If the web tests are needed, run `npm ci --prefix web/viewer` and `npm ci --prefix web/relay` once. GitHub runs the full suite on macOS and Windows for each [release candidate](../AGENTS.md#release). To reproduce it locally, run `npm run test:all`, which includes the web and end-to-end tests.

The tests use disposable copies of the app and temporary home directories and open no window. The story tests compare each request with `tests/fixtures/stories.json`. Edit that file after an intended change to what Ollama receives. Set `PEEKPAL_TEST_OLLAMA=1` to include one real local story.

On a Mac, run `npm run test:minimize` after changing how the window draws. It opens silent windows in a temporary home to check drawing, restart behavior, separate session homes and recovery after a failed save.

`plane/`, `voyage/`, `kart/` and `live-type/` hold the scenes. Each `*_view.gd` connects one to the shared host. `common/` holds the rest:

| Resource | Responsibility |
| --- | --- |
| `host.gd` | Keep the reader and timeline alive, switch views, restore active turns and update the picker and footer. |
| `checkouts.gd` | List the folders of the workspace: the project and its linked worktrees. |
| `session.gd` | Select the Claude Code and Codex chats of the workspace and supply live events and replay snapshots. |
| `agent_log.gd` | Read one chat step by step and turn facts into events for the views and messages for stories. Holds the one rule for which text may show. |
| `codex_log.gd`, `claude_log.gd` | Translate one agent’s log rows into those facts. |
| `commit_watch.gd` | Track Git tips across the repository’s worktrees off the render thread and send aggregate counts to the live view. |
| `model_picker.gd`, `story_server.gd` | Discover local chat models on request, recheck locality and schedule one story request at a time. |
| `story_cache.gd` | Read and atomically replace the latest JSON story for one workspace and verified owner. |
| `story_chat.gd` | Keep a chat’s recent messages, state and counts in memory for a day, and pick what a story gets. |
| `story.gd` | Format local story requests and merge workstreams. |
| `windows.gd` | Decode Windows file metadata and call the native helper for private storage. |
| `shell.gd` | Escape arguments and start every system program. Never call `OS.execute` directly. |
| `usage.gd`, `rates.json` | Count tokens and estimate per-turn API cost. |
| `replay.gd`, `controls.gd` | Select time ranges, pause, seek, restore live activity and handle keyboard input. |
| `activity.gd`, `pulse.gd`, `word.gdshader` | Track turns and render the activity line. |
| `chase.gd` | Camera input shared by the 3D views. |

Kart includes the [Kenney Car Kit license](../app/kart/kit/License.txt).

To add an agent, write one translator in `common/` that extends `agent_log.gd`, as `claude_log.gd` does, and find its files in `session.gd`. The translator reports facts only: `begin` and `finish` a turn, `work` and `tool` for a tool that starts and ends, with a label if there is one, `plan`, `progress`, `cue` for a typed message, and `chat.write` for a story. The views, the text rule and local summaries need no change.

## iPhone

[Fly offline](iphone.md#fly-offline) by tilting the phone or dragging on the screen. The small wings at the top follow your tilt. Tap the sky to recenter. Motion readings stay on the phone.

Sharing is off by default. On Windows and macOS, [Pair iPhone](iphone.md) shares the current project’s name and mirrors new Codex and Claude Code progress, final answers, story headlines and up to four topics, activity, estimated costs and Git counts on trusted Wi-Fi. For **Fly home**, the phone receives the selected home city or the main city of the computer’s time zone. The computer keeps its device location private. The phone app is not in the App Store, so you [build and sign it yourself](iphone.md#developer-setup) with Xcode. Settings → Messages controls previews, labels and event words. Progress can contain sensitive text even with previews off. Reopening the workspace resumes sharing. Use the same button to stop or forget the phone.

On iPhone, choose **Settings → Computer → Pair another** to save a second computer. **Rename** saves a nickname on this phone. With **Relay only** off for both, **Automatic** tries the last computer first and looks for a second one on Wi-Fi. Select one computer on direct Wi-Fi to follow just that one. Without Wi-Fi, the phone tries the selected computer’s Relay immediately. On a shared private Site, the updated iPhone can receive both computers through either saved connection. The browser follows one computer at a time.

[Background playback](iphone.md#listen-with-the-screen-locked-device-trial) is on by default, including after an upgrade. With a live Wi-Fi or Relay connection, keep **Voice** on to hear updates over other apps. PeekPal automatically silences music and effects while another app plays audio. Its Lock Screen controls return when PeekPal music resumes. Set **Music** to zero to keep music off. Relay can use mobile data. Muting **Voice** stops speech requests but leaves headlines visible on the Lock Screen. To keep them private, tap the sky and turn off the lock beside the gear. **Stop** ends only the current session.

When the last Codex or Claude Code task ends, music fades to 50% of your **Music** setting after two minutes and 5% after five. When work resumes, the music returns to your chosen level. Each fade takes five seconds, even with the screen locked. **Voice** stays at its own level.

During a connection gap, the Lock Screen shows **Reconnecting…**. Local music continues for up to five minutes. The phone can switch from Wi-Fi to your authorized Relay, which may use cellular data. After reconnecting it reads new headlines and skips missed speech. **Stop** also cancels retries.

Incoming calls pause playback. If iOS allows resumption, music continues from the same position and the phone reconnects for fresh speech. Missed lines stay silent. Stop and headphone removal still end the session.
