# PeekPal Voyage

[Living Type](../godot/README.md) as a space flight, seen from behind the ship. Events are stars it meets. Every story is a headline in solid letters that waits ahead, then stays behind on the way. It uses the same stream, activity words and [replay](../godot/README.md#replay). Its last visit is kept separately. Needs Godot 4.8 and a running `npm run serve`.

```sh
npm run dev:godot-space
```

It restarts when a file here is saved. For another project, run `node /absolute/path/to/peekpal/godot/dev.mjs --path /absolute/path/to/peekpal/godot-space` from that project's root. For sample stories without a server:

```sh
PEEKPAL_PORT=24411 node godot/demo.mjs --path "$PWD/godot-space"
```

## Move around

| Do this | To |
|---|---|
| Drag | look around, or back at what was passed |
| Scroll, or pinch | zoom, out to the whole journey |
| Double-click, or **R** | go back behind the ship |

## What you see

| Event | Effect |
|---|---|
| Story | Dust gathers into the headline. The events since the last story join up around it as a constellation. Each part of the story is a small named star beside it. What the project is about takes the top line for 8 seconds, once nothing is running. The same headline again only changes the parts. |
| `turn.started` | A ring of light. The engines burn in the app's colour: orange for Claude, blue for Codex. |
| `tool.finished` | A small star, coloured by kind. The same kind again makes it a little bigger. A failure is red. |
| `model.replied` | Thinking is a small violet star, and turns the clouds violet. |
| `turn.finished` | A wider ring. Pale means interrupted or unknown. Red means an error or limit, and shakes the ship. |
| `git.changed` | Lines not committed yet circle the ship as green dust. Each commit, up to three at once, becomes a planet that stays. |

`tool.started` only changes the line at the top. The ship drifts when nothing runs. Git changes are reported when a turn ends and are not in the history, so a replay has no planets.

When several stories arrive at once, the newest is shown and the others are placed further along. From far out, headlines that would overlap move apart, and older ones step back until there is room.

A replay is a journey of its own. Going live returns to where the live one was. The way is kept only while the viewer is open.

## How it is built

`story_client.gd`, `replay.gd`, `controls.gd`, `activity.gd` and `word.gdshader` are links to the files in [`godot`](../godot), so a change there changes every viewer. `road.gd` holds one journey, `kit.gd` the shared builders, `ship.gd` the ship and `chase.gd` the camera. Old parts of the way are baked into simple meshes, so a long day stays smooth.

`nebula1.jpg` to `nebula3.jpg` were generated with Codex for this scene. Everything else is drawn in code.

## Check

From the repo root, run `node godot/e2e.mjs --path "$PWD/godot-space"` and `node godot/replay-e2e.mjs --path "$PWD/godot-space"`. [Living Type](../godot/README.md#check) explains what they cover.
