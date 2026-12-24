# PeekPal Plane

[Living Type](../living-type/README.md) as a flight around a small round Earth. Running turns are propeller planes, and the camera follows one of them. Stories, events and commits come up on the way. It flies itself. It uses the same stream, activity words and [replay](../living-type/README.md#replay) as the other viewers. Its last visit is kept separately. Needs Godot 4.8 and a running `npm run serve`.

```sh
node clients/dev.mjs --path clients/plane
```

It restarts when a file here is saved. For another project, run `node /absolute/path/to/peekpal/clients/dev.mjs --path /absolute/path/to/peekpal/clients/plane` from that project's root. Nothing has to be imported first.

To preview the skill with sample activity and no server, run the following command.

```sh
npm run show:godot -- plane
```

## Move around

The controls are Voyage's. The camera follows the plane by itself until you drag or zoom, and then stays as you set it. Press **R** or double-click to go back.

| Do this | To |
|---|---|
| Drag | look around the plane, or turn the Earth when it is far away |
| Scroll, or pinch | zoom, out to the whole Earth |
| Double-click, or **R** | go back behind the plane |

## What you see

| Event | Effect |
|---|---|
| A turn is running | A plane flies along: orange for Claude, blue for Codex. Several fly in a loose formation, with the others ahead of the one you follow. Up to eight planes, and more turns wait for a free one. |
| `turn.started` | The plane joins the formation with trails in its colour and a small "go!". This is usually your message, but also Claude waking up by itself. |
| `user.followup` | Another Codex message during the same turn refreshes "go!" on that plane. Its flight and stunt sequence continue. |
| Story | As in [Voyage](../voyage/README.md), the headline is a thing in the world. It flies in from far ahead in solid letters, with a small named star for each part, and floats before the planes, drifting a little in bends. When a newer one comes, it is let go and drifts back over the planes. |
| `tool.finished` | The trails from the wing ends change colour for about 2 seconds. The flight path and camera stay steady. Green is an edit, orange a command, blue reading, light blue searching, teal the web, pink a helper and white any other tool. The same kind again keeps the colour longer. A failure is a dark storm cloud with a red bolt on the flight path. The cloud breaks apart as the plane passes. |
| `model.replied` | Thinking is violet. |
| `turn.finished` | The plane slows to a glide, or leaves the formation if others are still working. After an error or limit it trails smoke and tumbles first. |
| `git.changed` | Each new commit across the repository’s worktrees, up to three at once, is a hot-air balloon that stays. It is larger from 40 changed lines, and again from 200. The plane flies there at once and passes it through confetti, with a small "commit". If the project changed, a green text also shows above the plane after a turn, for 6 seconds. It has the files and lines not committed yet, such as "3 files +120 −40  ·  2 new". Once everything is committed, it shows those of the new commits. |

The camera follows the route while the plane performs three stunts. A turn start or successful edit triggers a wing waggle. The first successful command in a turn triggers a barrel roll, and the third triggers a vertical loop. Waggles and rolls leave cyan trails. Loops leave gold trails.

Each plane finishes one stunt and waits 1.4 seconds before the next. During a burst, it keeps one upcoming stunt and gives the loop priority. Switching between replay and live clears the stunts.

Only file changes and failed commands show a small label, such as "edit ×3" or "command failed". Files changed by shell commands arrive as commands, so they show only in the green text after the turn. The stream leaves out file names and commands.

Without an event the trails are white and thin. When many events come at once, as in a fast replay, each colour is shorter and the oldest ones waiting are left out.

The camera stays with a plane for as long as its turn runs, then moves to another working one. The plane banks naturally as it follows a different route each time, flying from one country to the next at random. It climbs over mountains and over balloons from earlier commits. The sun travels along, so it is always day.

The larger countries have their names on the land, 63 in all, and so do Greenland and Antarctica. They are painted on the ground, follow its slopes and turn towards you, so they can be read. From far away only the large ones are shown.

Work sets the speed, in scene units per second. It is slower than Voyage, so that a country takes a while to cross:

| Situation | Speed |
|---|---|
| Nothing running | 0.8 |
| Nothing running, but a storm cloud, a new balloon or a headline it has let go still ahead | at least 5 |
| A turn is running | 6.2 |
| Disconnected | slows to a stop |

After 90 seconds without work or a new story, the camera draws back until the whole Earth is in view, with the plane, the balloons and the headline. It returns as soon as something happens, unless you have moved it yourself.

A replay has headlines and events of its own. Going live brings back the live ones. Git changes are not in the history, so a replay has no balloons and no text about files. The flight is kept only while the viewer is open.

## How it is built

`story_client.gd`, `replay.gd`, `controls.gd`, `activity.gd`, `pulse.gd`, `word.gdshader` and `chase.gd`, the camera controls, are links to the files in [`clients/shared`](../shared), so a change there changes every viewer. `land.gd` has the outlines of the continents and the country names, `earth.gd` turns them into the Earth and makes up the route, `plane.gd` flies, `view.gd` fits Voyage's camera controls to a round Earth, `pops.gd` holds everything that comes up and `main.gd` connects them.

There are no physics, as in KidsCanCode's [Simplified Airplane Controller](https://www.youtube.com/watch?v=RsrwmAme_WA), which gave the idea. A plane follows the route, a spring eases it into formation, and it banks through turns. Everything is drawn in code. The outlines were drawn by hand, so do not measure on them. The names are placed by hand too, and there are no borders.

## Check

Run `npm run test:e2e -- plane` to check the corresponding [skill view](../../docs/skill.md#development) headlessly.

Run `/Applications/Godot.app/Contents/MacOS/Godot --headless --path clients/plane --script res://motion_test.gd` to check the three stunts, camera motion and framing during a burst of commands and a failure at 30 fps.
