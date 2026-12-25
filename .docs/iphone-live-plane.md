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

Return to the **first terminal** running `./host.sh`. Look for **Confirm on the phone only if it shows …**. Compare all 12 characters there with the new value on the phone. The two devices should now show the same value. It differs from the first code you typed. If the terminal says **Code rejected**, use the fresh phone code in the second terminal. Tap **Codes match** only if the entire value agrees. If it differs, stop the host and check the network.

The code expires in two minutes. An incorrect code closes that attempt. Use the new code shown on the phone. Do not enter a code supplied by someone else. Live means the reader found eligible sessions. Waiting means no eligible session. Multiple active accounts pause the feed.

## Resume
After unlocking, return to the same app. Keep the same Mac process and network. The phone reconnects automatically using the approved certificate and a temporary token. To survive app recreation, iOS keeps the token, address and certificate in the app’s private temporary folder for this flight. The system can remove temporary files. The app discards expired credentials when running or next opened. Events missed while away are not replayed. Each Mac flight lasts 30 minutes. If the host exits, the Mac changes address or the cache is lost, stop the old host, tap **Forget Mac** if shown, and start a new flight. Ctrl-C stops sharing.

If the phone stays on Looking for PeekPal, check Local Network permission, Wi-Fi client isolation, the Mac firewall and Bonjour availability. The Mac uses en0 by default. An optional second host argument selects another private IPv4 address. macOS dns-sd advertises peekpal-plane.local. Godot serves the public certificate on TCP 47630 and encrypted WebSockets on TCP 47631. Run one host per network. Godot compares a code tied to the pending encrypted connection before releasing metadata. The phone receives anonymous handles, action categories, outcomes, token counts, timings and Git counts. Conversation, commands, file paths and account IDs stay on the Mac.

## Verify
With no host running, stage and run `godot --headless --path .run/mac --script res://test_projection.gd` then `python3 trial.py` from experiments/iphone. The local test launches a rendered viewer and advertises a disposable workspace. Python is test-only. Mac Drawn lines include the return trip after the viewer draws the event. Documents/live-fps.json contains the last completed foreground minute. Reinstall both previous endpoints together to roll back.
