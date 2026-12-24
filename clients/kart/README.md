# PeekPal Kart

[Living Type](../living-type/README.md) as a kart race in a cartoon park. Running turns are race cars, and the camera rides behind one of them. Stories, events and commits pop up on the way. It drives itself, and nobody wins, because the agents are not racing. It uses the same stream, activity words and [replay](../living-type/README.md#replay) as the other viewers. Its last visit is kept separately. Needs Godot 4.8 and a running `npm run serve`.

```sh
node clients/dev.mjs --path clients/kart
```

It restarts when a file here is saved. For another project, run `node /absolute/path/to/peekpal/clients/dev.mjs --path /absolute/path/to/peekpal/clients/kart` from that project's root. In a new copy of the repository, import the cars once:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path clients/kart --import
```

To preview the skill with sample activity and no server, run the following command.

```sh
npm run show:godot -- kart
```

## What you see

| Event | Effect |
|---|---|
| A turn is running | A race car laps the circuit: orange for Claude, blue for Codex. Up to eight cars, and more turns wait for a free one. |
| `turn.started` | A ring of light in the car's colour runs out from it, as in Voyage, and it launches with a flame, a boost and a small "go!". This is usually your message, but also Claude waking up by itself, for example after a background task. |
| Story | The headline pops up word by word in solid letters, with the names of its parts, and stays ahead of the car. After 8 seconds, while work is running, it is left hanging over the road and the bottom of the screen keeps its text, above the address and the replay buttons. |
| `tool.finished` | A glass cube on the car's lane, coloured by kind. The car smashes it and gets a short boost. The same kind again makes the cube bigger. A failure is red and makes the car wobble. |
| `model.replied` | Thinking is a violet cube. |
| `turn.finished` | The car slows to a roll. An error or limit makes it spin out first. |
| `git.changed` | Each commit, up to three at once, is a gold cup that pops up beside the road and stays. It is larger from 40 changed lines, and again from 200. The car drives there at once and passes it through confetti, with a small gold "commit". A green cube also comes up after a turn if the project changed. Its label stays for 6 seconds and has the files and lines not committed yet, and the new files Git does not track, such as "3 files +120 −40  ·  2 new". Once everything is committed, it shows the files and lines of the new commits. |

Among cubes, only file changes and failed commands show a small label when smashed, such as "edit ×3" or "command failed". Files changed by shell commands arrive as commands, so they show only in the green cube after the turn. The stream leaves out file names and commands, so a label cannot name them. When a replay brings more cubes than fit on the road, one cube stands for several kinds.

The camera stays with a car for as long as its turn runs, then moves to another working car. If that one is far away, it cuts there behind a short flash. The small map shows every car.

Work sets a car's speed, in scene units per second:

| Situation | Speed |
|---|---|
| Nothing running | 2.5 |
| Nothing running, but cubes or a new cup still ahead | 17 |
| A turn is running | 20.5 |
| A turn starts or a cube is smashed | up to 9 more, fading over a few seconds |
| Disconnected | slows to a stop |

After 90 seconds without work or a new story, the car drives to the pits and parks, and the headline floats over the lawn. A car the camera is not following goes there as soon as its turn ends.

A replay has headlines and cubes of its own. Going live brings back the live ones. Git changes are not in the history, so a replay has no cups and no files cube. The race is kept only while the viewer is open.

## How it is built

`story_client.gd`, `replay.gd`, `controls.gd`, `activity.gd`, `pulse.gd` and `word.gdshader` are links to the files in [`clients/shared`](../shared), so a change there changes every viewer. `track.gd` draws the circuit and the park, `kart.gd` drives a car, `pops.gd` holds everything that pops up and `main.gd` connects them.

The two cars are from [Kenney's Car Kit](https://kenney.nl/assets/car-kit) 3.1, which is [CC0](kit/License.txt). Everything else is drawn in code.

## Check

Run `npm run test:e2e -- kart` to check the corresponding [skill view](../../docs/skill.md#development) headlessly.
