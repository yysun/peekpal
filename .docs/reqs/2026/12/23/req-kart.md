# Kart

23 December 2026 · Story `kart`

The user likes [Voyage](req-voyage.md) and wants another way to watch the same live work: a kart race, "like Mario Kart", that is only watched and never steered. A throwaway trial in `godot-kart/` settled the look with the user on 23 December. This story turns it into a third viewer.

**Not proven:** the trial was to compare Kart with Voyage over three workdays before building it. The user chose to build it at once, so whether it will be used instead of Voyage is unknown. If it is not, the cost is one more viewer to maintain. It is separate from the server and the other viewers, so deleting `godot-kart/` and its links undoes it.

## Acceptance

### Watching

- [x] **It drives itself.** Running turns are race cars that lap a circuit: orange for Claude, blue for Codex. Two turns at once are two cars. Nobody steers, and there is no ranking.
- [x] **The camera follows a car**, low and close behind it, and stays with it for as long as its turn runs. A car whose turn stops on an error spins out in view before the camera leaves it. Moving to a car far away does not sweep across the park.
- [x] **A winding circuit** in a cartoon park, with hills, a hairpin and a bridge over itself. A small map shows every car.
- [x] **Voyage's speeds:** 20.5 while a turn runs, up to 9 more after an event, at least 17 while events are still ahead, 2.5 when nothing runs, and a stop when disconnected.
- [x] **Rest looks like rest.** After 90 seconds without work or a new story, the cars park in the pits.

### What pops up

- [x] **Stories** pop up word by word in solid letters, with the names of their parts. A headline that is being shown is whole, inside the picture and not hidden by scenery, also in bends and when it is long. Once passed, its text stays at the bottom, above the address and replay row, without the names of its parts.
- [x] **Events** are glass cubes on the car's lane, coloured by kind, which the car smashes. A failed one is red and makes the car wobble.
- [x] **Smashed file changes and failed commands say so.** A small label pops up and fades: "edit", "edit ×3", or "command failed" in red. Other cubes break without words. File names are not shown, because the stream leaves them out, and the user chose on 23 December not to change the server for this.
- [x] **Commits** are gold cups that pop up beside the road and stay. More changed lines make a larger cup. The car reaches a new cup soon after, even with nothing running, and passes it through confetti with a small "commit".
- [x] **A files cube after a turn.** If the project changed, one green cube says how much is not committed yet, such as "3 files +120 −40", for about 6 seconds. On real chats most edits are made by shell commands, so "edit" alone hardly ever showed: 0 edits in 161 tools over two hours.
- [x] **A turn starts with a launch:** a ring of light as in Voyage, flame, a short boost and a small "go!". The stream does not say whether a person wrote, so a turn that Claude starts by itself looks the same.

### Shared behaviour

- [x] **Same replay as the other viewers**, with the same controls and keys. A replay does not disturb the live headlines and cups.
- [x] **Load.** It draws at most 30 frames a second, and reaches that on the user's Mac.
- [x] **Easy to start.** It has the same `dev` and `show` commands as the other viewers, and the READMEs and docs index name it.
- [x] **Free to publish.** Every outside asset allows reuse in a public repository, and its licence is kept with it.

## Constraints

- It reads the same stream and uses the same client, replay, controls and activity line as the other viewers. The server, the stream and the other viewers do not change.
- No characters, names or art from Mario Kart.

## Non-goals

Steering, rivals and ranking, sound, moving the camera by hand, and keeping the race after the window closes. Replays show no cups, because Git changes are not saved.

Living docs changed: [README](../../../../../README.md), [简体中文](../../../../../README.zh-CN.md), [reference](../../../../../docs/reference.md), [Living Type](../../../../../clients/living-type/README.md), [docs index](../../../../README.md). New: [Kart](../../../../../clients/kart/README.md). Nothing is superseded.
