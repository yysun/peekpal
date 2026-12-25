# Live Plane on an iPhone
This development trial watches one Codex Desktop workspace. It leaves the installed desktop skill alone. A flight shows new activity after pairing. A command failure creates a storm and a commit creates a balloon. Git includes commits in linked worktrees, regardless of author.

## Build once on the Mac
Use Godot 4.8 with its iOS export template, Xcode with a development team provisioned for the demo, and an unlocked paired iPhone in Developer Mode. This replaces the offline demo with the same app ID. Keep its Xcode build to reinstall later.

```sh
cd experiments/iphone
export PHONE='your-device-identifier' TEAM='your-team-id'
./stage.sh
./build.sh
```

## Run a flight
Keep the devices on the same trusted Wi-Fi. Start the Mac listener from experiments/iphone and wait for Listening.

```sh
./host.sh /absolute/path/to/workspace
```

By default the Mac uses en0. Pass a private IPv4 address as the second argument for another interface. In a second terminal in the same directory run the following with PHONE set as above.

```sh
./pair.sh
```

Allow Local Network access on the iPhone and keep it in the foreground. Xcode transfers a temporary token, address and certificate to this one device. Godot sends events over an encrypted WebSocket. Live means an eligible session is available. Start work in Codex Desktop in that exact workspace. Waiting means no eligible session. Mixed accounts pause the feed.

The phone receives anonymous turn and tool handles, action categories, success, token counts, elapsed time and Git counts. No message content, commands, paths or account IDs cross the socket. Protect the ignored .run directory. The Mac keeps its private key only in memory. Each run accepts one pairing and ends after 30 minutes, connection loss or Ctrl-C. For another flight repeat both run commands. To revert, stop the host and reinstall the saved offline build.

## Evidence
After staging, run the projection test with `godot --headless --path .run/mac --script res://test_projection.gd`. Run `python3 trial.py` for the isolated loopback test or `python3 trial.py --phone` for the disposable device fixture. Only the test driver needs Python. Mac Drawn lines measure receipt through the return of a post-draw acknowledgement. The phone records the first minute of frame counts in Documents/live-fps.json.
