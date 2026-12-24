# Kart

23 December 2026 · Story `kart`

The user likes [Voyage](req-voyage.md) and wants another way to watch the same live work: a kart race, "like Mario Kart", that is only watched and never steered. A throwaway trial in `godot-kart/` settled the look with the user on 23 December. This story turns it into a third viewer.

**Not proven:** the trial was to compare Kart with Voyage over three workdays before building it. The user chose to build it at once, so whether it will be used instead of Voyage is unknown. If it is not, the cost is one more viewer to maintain. It is separate from the server and the other viewers, so deleting `godot-kart/` and its links undoes it.

## Acceptance

### Watching

- [ ] **It drives itself.** Running turns are race cars that lap a circuit: orange for Claude, blue for Codex. Two turns at once are two cars. Nobody steers, and there is no ranking.
- [ ] **The camera follows a car**, low and close behind it, and stays with it for as long as its turn runs. A car whose turn stops on an error spins out in view before the camera leaves it. Moving to a car far away does not sweep across the park.
- [ ] **A winding circuit** in a cartoon park, with hills, a hairpin and a bridge over itself. A small map shows every car.
- [ ] **Voyage's speeds:** 20.5 while a turn runs, up to 9 more after an event, at least 17 while events are still ahead, 2.5 when nothing runs, and a stop when disconnected.
- [ ] **Rest looks like rest.** After 90 seconds without work or a new story, the cars park in the pits.

### What pops up

- [ ] **Stories** pop up word by word in solid letters, with the names of their parts. A headline that is being shown is whole, inside the picture and not hidden by scenery, also in bends and when it is long. Once passed, its text stays at the top.
- [ ] **Events** are glass cubes on the car's lane, coloured by kind, which the car smashes. A failed one is red and makes the car wobble.
- [ ] **A smashed cube says what it was.** A short label pops up and fades, such as "edit", "command ×3" or "command failed" in red. It names only the kind of event, because the stream leaves out file names and commands.
- [ ] **Commits** are gold cups that pop up beside the road and stay. More changed lines make a larger cup.

### Shared behaviour

- [ ] **Same replay as the other viewers**, with the same controls and keys. A replay does not disturb the live headlines and cups.
- [ ] **Load.** It draws at most 30 frames a second, and reaches that on the user's Mac.
- [ ] **Easy to start.** It has the same `dev` and `show` commands as the other viewers, and the READMEs and docs index name it.
- [ ] **Free to publish.** Every outside asset allows reuse in a public repository, and its licence is kept with it.

## Constraints

- It reads the same stream and uses the same client, replay, controls and activity line as the other viewers. The server, the stream and the other viewers do not change.
- No characters, names or art from Mario Kart.

## Non-goals

Steering, rivals and ranking, sound, moving the camera by hand, and keeping the race after the window closes. Replays show no cups, because Git changes are not saved.

Living docs changed: [README](../../../../../README.md), [简体中文](../../../../../README.zh-CN.md), [reference](../../../../../docs/reference.md), [Living Type](../../../../../godot/README.md), [docs index](../../../../README.md). New: [Kart](../../../../../godot-kart/README.md). Nothing is superseded.
