# Kart plan

[Requirements](../../../../reqs/2026/12/23/req-kart.md) · [E2E checks](../../../../tests/test-kart.md) · Git base `411853e`

## What the trial showed

The trial in `godot-kart/` already drives, replays and passes `node godot/e2e.mjs --path godot-kart`. It ran at 30 FPS on real chats. Its pictures showed what is still wrong:

| Seen | Cause |
|---|---|
| Houses and trees cover part of a headline | Letters stand in the scenery and are sorted by depth with it |
| A headline leaves the picture in a bend | It is placed half by the road ahead, half by the camera |
| Three-line headlines reach the top line | Letters shrink only until the text fits three lines |
| At rolling speed a passed headline hangs in a corner | It is let go after 8 seconds even when nothing runs |
| A spin-out is never seen when another agent works | The camera leaves as soon as the turn ends |
| The camera sweeps across the park | A change of car is always a glide |
| Parked cars sit under the replay controls | The camera in the pits looks too high |

## Decisions

1. **Keep the trial's structure.** `track.gd` draws the park, `kart.gd` drives, `pops.gd` holds what pops up, `main.gd` connects them. The shared files stay links into `godot/` and `godot-space/`.
2. **A headline being shown belongs to the camera, a passed one to the road.** The shown one keeps its place in front of the camera, and its shader moves its depth in front of the scenery while keeping the order within the letters. Turning off the depth test instead would mix up the faces of each letter.
3. **Voyage's rule for letting go.** A headline is let go once it has been read *and* work is running, or when a newer one comes. With nothing running it stays ahead until the cars park.
4. **Cut, don't sweep.** A change to a car more than 60 units away is a cut behind a short flash, as Voyage does when a replay begins. The camera waits for a spin to end.
5. **No new shared code.** Kart reads a story with its own 10-line `parse`, as each viewer already does. Merging the copies would change the other viewers.
6. **Trial-only options go** (`--shots`, `--fast`). `--report`, `--linger`, `--press` and `--quit` stay, as in Voyage.
7. **Labels count what their cube stands for.** Repeats share a cube, and a fast replay can put different kinds into one. Each cube keeps a count per word, so its label never names only the first. Only file changes and failed commands have a word, after the user found labels on every cube too much.

## Not chosen

- **One viewer with exchangeable scenes.** Three viewers now share a client, replay, controls and activity line through links. That has caused no bug yet, so an engine would be early.
- **Physics.** Nobody steers. Cars follow the line of the road.

## Risks

- **It is not used.** Early sign: `show` and `dev` are run for Voyage only. Then delete the folder and its links.
- **Clones without symbolic links** break the shared files. Voyage already depends on them, and PeekPal is for the Mac.
- **Slower Macs.** Only an M5 was measured. Early sign: `--report=1` prints less than 30.

## Phased Tasks

### 1. The trial becomes a viewer

- [x] `godot-kart/`: name without "trial", trial-only options removed.
- [x] `package.json`: `dev:godot-kart` and `show:godot-kart`.

### 2. What is shown can be read

- [x] `letters.gdshader`, `pops.gd`: the shown headline stays in front of the camera and the scenery, and long ones shrink to two lines where possible.
- [x] `pops.gd`: a headline is let go only while work runs.
- [x] `pops.gd`: a label for each smashed cube.
- [x] `main.gd`: wait for a spin-out, cut to far cars, flash at a cut and at the start and end of a replay, and show parked cars above the controls.

### 3. It is documented

- [x] `godot-kart/README.md` for current behaviour, without the trial.
- [x] `README.md`, `README.zh-CN.md`, `docs/reference.md`, `godot/README.md` and a picture in `docs/`.

## Plan review

- The first task of phase 2 depends on the depth change working in Godot's renderer. It is the first thing to try. If a picture shows scenery over the letters, or letters with mixed-up faces, return to this plan.
- Merging the three story parsers and a scene engine were considered and left out (decisions 5 and "Not chosen").
- One gap was found and closed: the check with a window cannot show two agents or an error stop, so the test spec uses a stand-in stream for both.

AR risk: low — a separate viewer, no server, stream or stored format changes, removed by deleting a folder.
AR review round: 1; reviewer: not applicable
AR passed: no blocking architecture flaws

## Changes while building

- Headlines have a fourth, smaller size on three lines, so 122 letters fit. The plan had two lines "where possible".
- A commit that lands during a replay still gets its cup. Voyage leaves it out.
- The search for a free cup place ends after one lap. In the trial it could have run forever on a full circuit.
- Added at the user's request: a launch when a turn starts, and a cheer when the car passes a new cup. Commits are reported after a turn, when the car only rolls, so a new cup counts as something still ahead.
- A files cube after a turn, from the Git totals the stream already had. The sample stories use the edit tool, so they hid that real chats mostly edit through commands.
- At most two labels show at once, kept below the part names. They were later made smaller and kept to file changes and failed commands, at the user's request.

## Evidence

- `cf71ca4` viewer, scripts and docs. `917c26b` labels clear of the headline. `9548b0c` launch, commit cheer and fewer, smaller labels. The delivery commit adds the files cube.
- 58 of 58 unit tests, 6 of 6 terminal E2E cases, and the shared viewer check in this repository and in a fresh clone.
