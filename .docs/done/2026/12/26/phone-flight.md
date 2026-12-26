# Phone flight

## Summary
The phone plays local music and accepts speed changes before pairing. Once synced, it can fly home offline. Forget Mac clears the saved city and phone mix.

## Verification
Godot 4.8 headless, Node 22.23.4 on macOS. The input test sends native screen touches because Godot ignored the emulated mouse-only events on the buttons.

AR risk: non-low — persistent city and sound preferences affect privacy and mute behavior.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

CR risk: non-low — deleting saved pairing and home preferences.
CR review round: 2; reviewer: reused
CR fixed: Forget Mac now checks deletion of both files and preserves the pairing if removing the city fails; rerun result passed

VR risk: non-low — offline playback and saved home coordinates affect mute behavior and privacy.
VR review round: 1; reviewer: reused

1. Complete. Headless playback starts before pairing. Restoring the viewer preserves the muted mix. Disconnect clears live messages and speech.
2. Complete. Offline Fly home and cancellation, retry during departure, city restoration, invalid cache rejection, reconnect and Forget Mac are covered.
3. Complete. Touch tests check speed limits and actual motion. Only travel speed changes. Audio pitch, stunt timing, desktop defaults and pairing are preserved.

All plan tasks complete. `npm test` passed 50 with one Windows skip. Both phone scenarios and four desktop E2E cases passed. Real iPhone testing was deferred by request.

VR passed: all acceptance criteria complete

## Notes
On the next device trial, verify speaker output and button placement in landscape. Sync once, relaunch away from Wi-Fi, try both speed limits and fly home, then return to Wi-Fi and check LIVE.
