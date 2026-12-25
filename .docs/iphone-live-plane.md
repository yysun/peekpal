# Live Plane on an iPhone
Watch new Codex Desktop activity in one workspace over trusted Wi-Fi. The trial runs separately from the packaged desktop skill. A failed command creates a storm and a commit creates a balloon. Git includes linked worktrees, regardless of author.

## Install once
Use Godot 4.8 with the iOS export template and Xcode with a development team provisioned for the demo. Enable Developer Mode on the paired phone. The build replaces the previous app with the same ID. Keep the earlier build for rollback. Xcode is needed for installation and development signing renewal only.

```sh
cd experiments/iphone
export PHONE='your-device-identifier' TEAM='your-team-id'
./stage.sh
./build.sh
```

## Pair without Xcode
Keep one Mac and one iPhone on the same private Wi-Fi. From experiments/iphone start the Mac host with your exact workspace.

```sh
./host.sh /absolute/path/to/workspace
```

Open PeekPal on the phone. Allow Local Network access. When the code appears, run this in a second Mac terminal in experiments/iphone and enter the 12 characters you see on your own phone. Spaces are optional.

```sh
./pair.sh
```

The code expires in two minutes. An incorrect code closes that attempt. Use the new code shown on the phone. Do not enter a code supplied by someone else. Live means the reader found eligible sessions. Waiting means no eligible session. Multiple active accounts pause the feed.

## Resume
After unlocking, return to the same app. Keep the same Mac process and network. The phone reconnects automatically using the approved certificate and a private in-memory token. Events missed while away are not replayed. Each Mac flight lasts 30 minutes. If either process exits or the Mac changes address, restart the host and fully quit and reopen the phone app to pair again. Ctrl-C stops sharing.

If the phone stays on Looking for PeekPal, check Local Network permission, Wi-Fi client isolation, the Mac firewall and Bonjour availability. The Mac uses en0 by default. An optional second host argument selects another private IPv4 address. macOS dns-sd advertises peekpal-plane.local. Godot serves the public certificate on TCP 47630 and encrypted WebSockets on TCP 47631. Run one host per network. Godot compares a code tied to the pending encrypted connection before releasing metadata. The phone receives anonymous handles, action categories, outcomes, token counts, timings and Git counts. Conversation, commands, file paths and account IDs stay on the Mac.

## Verify
With no host running, stage and run `godot --headless --path .run/mac --script res://test_projection.gd` then `python3 trial.py` from experiments/iphone. The local test launches a rendered viewer and advertises a disposable workspace. Python is test-only. Mac Drawn lines include the return trip after the viewer draws the event. Documents/live-fps.json contains the last completed foreground minute. Reinstall both previous endpoints together to roll back.
