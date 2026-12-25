# Watch Codex on your iPhone

After setup, double-click **PeekPal.app** on the Mac and open **PeekPal** on your iPhone. The Mac window watches one workspace. The phone runs its own Plane scene and responds to new work even if you switch views on the Mac.

## First flight

1. Use the Phase 3 builds on both devices. If you already have the Finder shortcut and the signed iPhone app, skip the [developer setup](#developer-setup). An older desktop installation can still open a window without a Pair button.
2. Join the same trusted private Wi-Fi. Keep the Mac awake. Use one sharing Mac and one phone on this network.
3. Open the Mac shortcut for the folder you use in Codex Desktop. Check the workspace before sharing. Another worktree has its own pairing.
4. Click **Pair iPhone** at the top of the viewer. Open PeekPal on the phone in landscape. Allow Local Network access on the phone and incoming connections for the Mac viewer if asked.
5. Read the three groups of four characters on the **Mac**. Compare them left to right with your **phone**. For example, if the Mac shows `12AB 34CD 56EF`, every group on the phone must match. This example is made up. There is no permanent correct number.
6. If even one character differs, click **Cancel** on the Mac. Check the devices and network before trying again. The comparison expires after two minutes. Use the new value on both screens.
7. If all 12 match, choose **Codes match** on both devices in either order. Close the Mac dialog once it says **Connected**. **Stop sharing** will disconnect the phone.
8. Look for **Live · Codex**. Start a new Codex task in that folder, for example ask Codex to run the project's tests. Activity from before you connected is skipped.

## How an event reaches the screen

```mermaid
flowchart LR
  C[Codex Desktop] --> L[Local session logs]
  L --> R[PeekPal workspace reader]
  G[Git worktrees] --> R
  R --> D[Mac viewer]
  R --> F[Select event categories and counts]
  F --> W[Godot secure WebSocket]
  W -->|Wi-Fi| P[iPhone Plane scene]
  P -->|After drawing a frame| W
```

The Mac reads local activity from eligible sessions in the selected folder. Its existing reader also checks Git. The sharing code rebuilds a small event with temporary identifiers. The phone animates that event locally. No video stream, browser, Node.js bridge or extra model is involved. The regular skill launcher can still use Node to start the desktop app.

| New activity | What to look for in Plane |
| --- | --- |
| A turn starts | The plane wiggles its wings |
| An edit succeeds | The plane waggles again |
| First and third successful commands in a turn | Barrel roll, then a loop |
| A tool fails | A failure effect |
| A commit advances an observed worktree | Balloon and change counts |

A green connection alone cannot tell you whether a new event arrived. A long pause between tools can look like ordinary flight. Git effects include other worktrees of the same repository and other authors.

## What the code protects

```mermaid
sequenceDiagram
  actor You
  participant Mac as Mac viewer
  participant Phone as iPhone
  You->>Mac: Pair iPhone
  Mac-->>Phone: Bonjour name and public certificate
  Phone->>Mac: Request pairing over TLS
  Mac->>Phone: Random candidate for this connection
  Note over Mac,Phone: Both derive 12 characters from certificate and candidate
  You->>Phone: Codes match
  You->>Mac: Codes match
  Mac->>Mac: Save identity, verifier and sharing choice
  Mac->>Phone: Accept pairing
  Phone->>Phone: Save certificate and credential
  Mac->>Phone: Source status, then new events
```

Discovery only helps the phone find an address. The comparison ties this connection to the Mac in front of you. Never accept a code supplied in a chat. The next connection uses the saved certificate and credential. A different certificate cannot silently replace the paired Mac.

The Mac keeps its private key, certificate, credential hash and sharing choice in an owner-only file under the viewer's history folder in `skills/iphone-*.json`. The Finder trial uses `experiments/iphone/.run/preferences`. The standard launcher normally uses `~/.peekpal`. Keep using the same launcher and folder. The iPhone stores the certificate and credential under the app's Library/Application Support. These are files with OS access controls, outside Keychain. Protect backups and never share these files or the trial directory.

## Reopening, locking and stopping

```mermaid
sequenceDiagram
  participant M as Mac
  participant P as iPhone
  M->>P: New events
  Note over P: Lock or leave the app
  P--xM: Connection closes or times out
  Note over M: Quit or restart the Mac
  Note over M: Reopen PeekPal for the same workspace
  M->>M: Restore enabled pairing and advertise
  Note over P: Unlock and return to PeekPal
  P->>P: Look up the Mac again
  P->>M: Verify certificate and present saved credential
  M->>P: Current status and new events
```

- **After a Mac restart**, reopen the same shortcut. No login item runs. Either device can open first. There is no 30-minute session limit.
- **After locking**, return to the foreground. The phone clears old activity and retries. Missed events do not replay.
- **Pause** by clicking the Mac's **iPhone connected** or **iPhone waiting** button and choosing **Stop sharing**. This survives a restart. Use **Resume iPhone** then **Resume sharing** to return.
- **Revoke** with **Forget iPhone** on the Mac. Once disconnected, tap **Forget Mac** on the phone. Use both steps when replacing devices or moving the workspace. Forgetting on the phone alone leaves the Mac reservation in place.
- **Quit** closes the Mac listener for this run. The next launch restores your previous sharing choice.

## If the phone does not connect

| Symptom | Check |
| --- | --- |
| Looking for PeekPal | Confirm sharing on the right Mac window. Check iPhone Local Network permission, shared Wi-Fi, Mac firewall and guest network isolation. |
| Waiting for Codex | Open a Codex Desktop chat in that exact folder. A nested folder is a separate workspace. |
| Multiple accounts | The Mac reader paused because it found competing Codex accounts. Resolve the account conflict on the Mac. |
| Mac source unavailable | Check access to local session files on the Mac. |
| Ports in use | Stop sharing in the other window. Only one active workspace can use the ports. |
| Reconnecting after changing builds or losing a pairing file | Reopen the original workspace and history folder. If either identity is lost, forget on both sides and pair again. |
| Could not save | Check disk space and folder ownership. A session-only pairing can require pairing again. Verify a stop was saved before relying on it across launches. |
| App will no longer launch | Check development signing in Xcode. Signing renewal is separate from Wi-Fi pairing. |

The trial uses private IPv4 on Mac interface `en0`. macOS `dns-sd` advertises `peekpal-plane.local`. TCP 47630 supplies the public certificate. TCP 47631 carries encrypted WebSockets. Use a trusted LAN and keep these ports off the public internet.

## Developer setup

Use a Mac with Godot 4.8 and its iOS export templates, Godot installed in Applications, and Xcode with a personal development team provisioned for the demo. Pair the phone with Xcode, enable Developer Mode and unlock it. The build installs over the same demo bundle ID. Keep matching builds for rollback. Phase 2 temporary tickets are ignored.

From the repository root, with the trial viewer closed, substitute your own values.

```sh
cd experiments/iphone
export PHONE='your-device-identifier' TEAM='your-team-id'
./stage.sh
./build.sh
./finder.sh /absolute/path/to/your/codex/workspace
```

Open the generated **PeekPal.app** in this directory. Put an alias in the Dock or Finder for daily use. The shortcut references this checkout and the selected folder by absolute path. Keep both in place. Rebuild the shortcut after moving either. The generated app, credentials and build outputs stay out of Git. The native phone entry point is [phone.gd](../experiments/iphone/phone.gd). The Mac integration lives in [common/iphone](../skills/peekpal/common/iphone/).

For developer verification, quit sharing viewers first. Run these from the staged experiment directory on a trusted test network. The test drives two local Godot windows and advertises a disposable workspace.

```sh
godot --headless --path .run/mac --script "$PWD/test_projection.gd"
python3 trial.py
```

A Mac **Drawn** line measures from accepting an event at the sharing code through the phone's post-draw acknowledgement and back. It excludes the delay before the session reader sees an event. The phone's Documents/live-fps.json records frame count and elapsed milliseconds for the first complete connected minute. Check the timestamp to avoid reading a prior run.
