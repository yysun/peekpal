# PeekPal Event Horizon

[Living Type](../godot/README.md) in three dimensions: a black hole over a dark sea writes the story. It uses the same stream, story timing, activity words and [replay](../godot/README.md#replay). Its last visit is kept separately. Needs Godot 4.8 and a running `npm run serve`.

```sh
npm run dev:godot-3d
```

It restarts when a file here is saved. For another project, run `node /absolute/path/to/peekpal/godot/dev.mjs --path /absolute/path/to/peekpal/godot-3d` from that project's root. For sample stories without a server:

```sh
PEEKPAL_PORT=24411 node godot/demo.mjs --path "$PWD/godot-3d"
```

## Move around

| Do this | To |
|---|---|
| Drag | look around |
| Right-drag, or Shift and drag | slide |
| Scroll, or pinch | zoom towards the pointer, and on past the words to the hole |
| Double-click, or **R** | go home |

The camera drifts by itself until you move it, then stays where you put it.

## What you see

| Event | Effect |
|---|---|
| Story | Letters leave the old words, or the hole, and land as the new ones. Forgotten words fall into the hole. |
| `turn.started` | A shell of light grows out of the hole. The disc burns in the app's colour until the turn ends: orange for Claude, blue for Codex. |
| `tool.started` | A comet circles the hole, coloured by kind. |
| `tool.finished` | The comet dives into the sea and leaves a ring. A failure is red, and shakes the view. |
| `model.replied` | The disc flares with the output. Thinking fires violet jets from the poles. |
| `turn.finished` | Another shell, and a wave across the sea. Pale means interrupted or unknown. Red means an error or limit. |
| `git.changed` | An aurora that grows with the lines changed, and a green ring for each commit, up to three. |

Codex saves a tool only when it ends, so its comets dive at once. Git changes are not in the history, so a replay has no aurora.

## How it is built

`story_client.gd`, `replay.gd`, `controls.gd`, `activity.gd` and `word.gdshader` are links to the files in [`godot`](../godot), so a change there changes both viewers. Story timing is copied in `main.gd`. Keep it the same as Living Type's. `sky.gdshader` traces every ray through the scene and bends it around the hole. The sea shows a second, mirrored camera.

## Check

From the repo root, run `node godot/e2e.mjs --path "$PWD/godot-3d"` and `node godot/replay-e2e.mjs --path "$PWD/godot-3d"`. [Living Type](../godot/README.md#check) explains what they cover.
