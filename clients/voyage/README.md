# PeekPal Voyage

[Living Type](../living-type/README.md) as a space flight, seen from behind the ship. Events are stars it meets. Every story is a headline in solid letters that waits ahead, then stays behind on the way. It uses the same stream, activity words and [replay](../living-type/README.md#replay). Its last visit is kept separately. Needs Godot 4.8 and a running `npm run serve`.

```sh
node clients/dev.mjs --path clients/voyage
```

It restarts when a file here is saved. For another project, run `node /absolute/path/to/peekpal/clients/dev.mjs --path /absolute/path/to/peekpal/clients/voyage` from that project's root. To preview the skill with sample activity and no server, run the following command.

```sh
npm run show:godot -- voyage
```

## Move around

The camera gently swings behind the ship and pulls back. Each pass varies in direction, height, distance and timing. Drag or zoom to take control. Press **R** or double-click to return behind the ship and resume the movement.

| Do this | To |
|---|---|
| Drag | look around, or back at what was passed |
| Scroll, or pinch | zoom, out to the whole journey |
| Double-click, or **R** | go back behind the ship |

## What you see

| Event | Effect |
|---|---|
| Story | Dust gathers into the headline. Each part of the story is a small named star beside it. What the project is about takes the top line for 8 seconds, once nothing is running. The same headline again only changes the parts. After 30 seconds without work or a new story, the ship speeds up to pass the last headline, which takes about 6 seconds, then drifts. |
| `turn.started` | A ring of light. The engines burn in the app's colour: orange for Claude, blue for Codex. |
| `tool.finished` | A small star, coloured by kind. The same kind again makes it a little bigger. A failure is red. |
| `model.replied` | Thinking is a small violet star, and turns the clouds violet. |
| `turn.finished` | A wider ring. Pale means interrupted or unknown. Red means an error or limit, and shakes the ship. |
| `git.changed` | Lines not committed yet circle the ship as green dust. Each commit, up to three at once, becomes a planet that stays. Under 40 changed lines it is small and bare, under 200 it has a ring, and from there it is a giant with wide rings and two moons. It arrives in green, then takes a random colour: green, teal, rose, gold or icy white. |

`tool.started` only changes the line at the top. Git changes are reported when a turn ends and are not in the history, so a replay has no planets.

The engines and trails brighten during work. When work ends, the ship drifts and the lights fade over 2–3 seconds. After the first story, the flare settles at 65% and the trails at 30%. Before it, they settle at 28% and 15%.

Work sets the ship's speed, in scene units per second. It eases towards each new speed, and the view widens a little above 20.

| Situation | Speed |
|---|---|
| Nothing running | 2.5 |
| Nothing running, but stars or a headline it has let go still ahead | at least 17, until it has passed them |
| A turn is running | 20.5 |
| A new star appears | up to 9 more, fading over a few seconds |
| Disconnected | slows to a stop |

When several stories arrive at once, the newest is shown and the others are placed further along. From far out, headlines that would overlap move apart, and older ones step back until there is room.

A replay is a journey of its own. Going live returns to where the live one was. The way is kept only while the viewer is open.

## How it is built

`story_client.gd`, `replay.gd`, `controls.gd`, `activity.gd`, `pulse.gd`, `chase.gd` and `word.gdshader` are links to the files in [`clients/shared`](../shared), so a change there changes every viewer. `road.gd` holds one journey, `kit.gd` the shared builders, `ship.gd` the ship and `chase.gd` the camera controls. Old parts of the way are baked into simple meshes, so a long day stays smooth.

`nebula1.jpg` to `nebula3.jpg` were generated with Codex for this scene. Everything else is drawn in code.

## Check

Run `npm run test:e2e -- voyage` to check the corresponding [skill view](../../docs/skill.md#development) headlessly.
