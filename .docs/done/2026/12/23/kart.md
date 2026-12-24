# Kart

[Requirements](../../../../reqs/2026/12/23/req-kart.md) · [Plan and evidence](../../../../plans/2026/12/23/plan-kart.md) · [Checks](../../../../tests/test-kart.md) · [Living doc](../../../../../clients/kart/README.md)

## Summary

A third viewer shows live work as a race through a cartoon park. Turns are cars that start with a ring of light and a boost. Events are glass cubes, with a small label for file changes and failed commands. After a turn, one green cube says how much work is not committed yet. Commits are gold cups, and stories are solid 3D headlines. It is only watched. The server, the stream and the other viewers are unchanged.

## Verification

- 58 of 58 unit tests and 6 of 6 terminal E2E cases passed.
- `node godot/e2e.mjs --path godot-kart` passed here and in a fresh clone after the import command from the README.
- Rendered runs were checked picture by picture: sample stories, two agents, a 122-letter headline, 48 commits at once, a replay and a disconnect.

CR risk: low — a separate viewer that nothing else depends on
CR review round: 1; reviewer: not applicable
CR fixed: endless search for a cup place, spin-out on the wrong car, flash at every slider step, commits lost during a replay; rerun result passed

### Final verification review

VR risk: low — a separate viewer that nothing else depends on
VR review round: 2, after the launch, the commit cheer, the smaller labels and the files cube; reviewer: not applicable

- **It drives itself:** two turns at once were an orange and a blue car. There is no input for steering and no ranking.
- **Camera:** it stayed with the working car, showed the spin-out to its end, then cut to the other car.
- **Circuit:** hills, a hairpin and a bridge over itself, with every car on the map.
- **Speeds:** measured 20.5 working, up to 25.9 after cubes, 23.9 with cubes ahead and a boost after the work ended, 2.5 idle and 0 when disconnected.
- **Rest:** the cars parked. This was run with a wait of 2 seconds. The default of 90 is the same code with another number.
- **Stories:** headlines were whole and in front of houses and trees, in bends and at 122 letters. The bottom of the screen kept the text of passed ones, clear of the map and the replay row.
- **Events and labels:** cubes by kind. A sample run showed small "edit" labels, "command failed" in red with a wobble, and no words on other cubes.
- **Files cube:** the shared sample showed "1 file +1 −0" for about 6 seconds, also while "commit" came and went below it.
- **Live tools:** on the real server, a real edit and a failed command arrived in the same second and showed "edit" and "command failed". After a real turn the files cube showed "7 files +19 −5", as the server sent it. A turn that changed no files brought none.
- **Launch:** a sample turn began with a ring of light, a flame, "go!" and a boost, from the pits to 18 in half a second.
- **Commits:** the car reached a new cup about 3 seconds after the work ended, with confetti and "commit". Cups in three sizes stayed through a replay, and one that landed during a replay was there afterwards.
- **Replay:** moving forward, back and through 40 places, pausing, resuming and going live each showed the right story. The live headline came back.
- **Load:** 30 frames a second after the first second at 1600 × 900 on an M5, with two other viewers open.
- **Easy to start:** `dev:godot-kart` and `show:godot-kart`, both READMEs, the reference and the docs index.
- **Free to publish:** the only outside assets are two cars and their texture from Kenney's Car Kit, CC0, with the licence beside them.

VR passed: all acceptance criteria complete

## Notes

- **File names** are not shown. The stream promises to leave them out, and the user chose not to change the server for this.
- **Not seen live:** the launch and the commit cheer were seen with sample events only, not with a real message or commit.
- **Unproven:** nobody has yet chosen Kart over Voyage in daily work. The three-day comparison was skipped at the user's decision. To undo Kart, delete `godot-kart/` and its links.
- `dev:godot-kart` started and connected to the live server. Restart on save is the existing watcher and was not tried again here.
- Two viewer checks at once need different `PEEKPAL_PORT` values.
