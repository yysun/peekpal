# Plane plan

[Requirements](../../../../reqs/2026/12/24/req-plane.md) · [Checks](../../../../tests/test-plane.md) · Git base `3f9f950` (branch `kart`, not yet in `main`)

## Decisions

1. **Kart's structure, not its files.** `earth.gd` draws the world and holds the route, `plane.gd` flies, `pops.gd` holds what comes up, `main.gd` connects them. The shared files stay links into `godot/` and `godot-space/`. Two small shaders are copied from Kart, because Kart may be deleted.
2. **A route on the sphere, no physics.** (It was a closed loop at first. See the last note on the route below.) A plane has a distance along the route and an offset from it. A spring moves the offset to one side after an event, or to a storm cloud, and the bank follows from the sideways pull. That gives the video's look, and the plane cannot miss a cloud.
3. **"Up" is away from the Earth's centre.** Camera, sky and sun all turn with it, so it is always day and the horizon is always level.
4. **The Earth is drawn from outlines in code.** Rough coastlines are filled into a small picture, which sets the height of a faceted mesh. No download, licence or import step.
5. **A headline floats in the world, as in Voyage.** It keeps its distance ahead of the followed plane, and is moved only when it would leave the picture. Changed at the user's request: at first it was fixed to the camera, and its text was repeated at the top.
6. **No landing.** Resting is the camera drawing back, so there are no parked planes to handle.

## Not chosen

- **One viewer with exchangeable scenes.** Main scene and pop-ups now have three similar versions (Voyage, Kart, Plane). No bug has yet had to be fixed in all of them. The first one that does is the evidence to share them.
- **Satellite pictures.** The user chose the stylised Earth.

## Risks

- **It is not used**, like Kart. Early sign: only Voyage is started. Then delete the folder and its links.
- **Slow start.** The Earth is computed at every start. Stop and store it as a file if that takes over 2 seconds.

## Phased Tasks

### 1. The Earth can be flown around

- [x] `earth.gd`, `sea.gdshader`, `sky.gdshader`: land, sea, clouds, sky and route. **First probe:** the continents are recognisable, and it is built in under 2 seconds. If not, return to this plan.
- [x] `plane.gd`, `paint.gdshader`: the plane, its flight and the formation.

### 2. Live work shows

- [x] `pops.gd`, `letters.gdshader`, `ring.gdshader`: headlines, rings, storm clouds, balloons and labels.
- [x] `main.gd`, `main.tscn`, `project.godot`: stream, replay, camera, resting and the texts on screen.
- [x] `package.json`: `dev:godot-plane` and `show:godot-plane`.

### 3. It is documented

- [x] `godot-plane/README.md`, `README.md`, `README.zh-CN.md`, `docs/reference.md`, `godot/README.md`, `.docs/README.md` and a picture in `docs/`.

## Plan review

- A map was left out: a formation has everyone in one place.
- Landing strips were left out (decision 6).
- The shared check has no window and cannot show two agents, an error stop or the rest view, so the test spec uses a stand-in stream for those.

AR risk: low — a separate viewer, no server, stream or stored format changes, removed by deleting a folder
AR review round: 1; reviewer: not applicable
AR passed: no blocking architecture flaws

## Changes while building

- The outlines are in a file of their own, `land.gd`.
- First probe passed: all continents recognisable, built in 0.24 seconds.
- The route was raised by 2 after measuring its height over the mountains.
- A followed plane that is replaced drops back to the side, and a plane right at the camera is hidden, because the camera flew through it.
- Going live after a replay clears old rings. Before, the plane hurried after them for a whole trip.
- The route was smoothed and its U-turn at Japan rounded. Its sharpest bend went from 61 to 18 degrees in 10 units. Before, the headline was thrown out of the picture there.
- Speeds follow Voyage's rule and easing, and every ring gives the full boost. Its numbers crossed a country in seconds, which the user found too fast, so they are now 30% of that. Rings and balloons come up closer to the plane, so they are still reached soon, and an old headline drifts back by itself.
- Country names were added at the user's request. Lying flat they could not be read from the plane. Leaning back like signs, they floated above uneven ground, which the user did not like. Now they are projected onto the ground and stretched away from the viewer, like letters on a road. Their places were checked for overlaps.
- The start of a turn got a full roll, also at the user's request.
- Coloured trails from the wing ends replaced the rings, which the user did not like. Coloured smoke was tried in between and removed, also at the user's request. A trail needs no place on the way, so it comes at once, and the merging and catching up went away. The ring of light at the start went too. Total file changes became text only.
- The closed route was replaced at the user's request. The way now grows one unit at a time towards a random country, and an event bends the part that no plane, storm cloud or new balloon needs yet. Its sharpest bend was 23 degrees in 10 units in 12 simulated flights of 5,000 units, and the headline stayed in the picture in two flights in the viewer.
- The sky is drawn first now. It used to cover everything transparent in front of it, so trails and propellers showed only against the ground.
- The camera can be moved, also at the user's request. `chase.gd` is a link to Voyage's, so both have the same controls. Zooming out uses the way the resting camera already took.

## Evidence

- `b313ab3` viewer and scripts. The delivery commit adds the documents.
- 58 of 58 unit tests, 6 of 6 terminal E2E cases, and the shared viewer check.
- The terminal E2E cases need a free port. With `peekpal serve` running, set `PEEKPAL_PORT`.
