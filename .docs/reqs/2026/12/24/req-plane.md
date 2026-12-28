# Plane

> The idle view of the whole Earth and `--linger` are superseded by [Fly home and free flight](../28/req-phone-autopilot.md): a quiet Plane stays in free flight.

> Superseded in part: trails show status and labels show events since [28 December](../28/req-plane-status-events.md).

24 December 2026 · Story `plane`

The user wants a fourth way to watch live work: small cartoon planes, like the one in KidsCanCode's [Simplified Airplane Controller](https://www.youtube.com/watch?v=RsrwmAme_WA&t=21s), seen from a chase camera and banking into turns. Asked on 24 December, the user chose: it flies itself, over a small round Earth, through rings and past hot-air balloons, with several agents in a loose formation. Later that day the user did not like the rings, tried coloured smoke, and chose coloured trails from the wing ends.

**Not proven:** nobody has yet chosen [Kart](../23/req-kart.md) over Voyage in daily work, and this adds another viewer beside both. It is separate from the server and the other viewers, so deleting `godot-plane/` and its links undoes it.

## Acceptance

### Watching

- [x] **It flies itself.** Running turns are propeller planes: orange for Claude, blue for Codex. Nobody steers.
- [x] **It looks like flying.** The camera follows close behind. The plane banks into turns, and lifts and drops its nose as it climbs and dives. It steers to what comes next, so work makes it move.
- [x] **A small round Earth** with recognisable continents, seas, ice, deserts, mountains and clouds, and a curved horizon. It is always daylight.
- [x] **A random route that work turns.** No two flights are the same, and an event turns the way slightly. The user asked for this on 24 December. It replaces the fixed trip over all seven continents.
- [x] **Country names on the land**, for the larger countries. They are small and painted on the ground, so they never float, and can be read from the plane and from afar. The user asked for this on 24 December ("county", read as country).
- [x] **A loose formation.** Several running turns fly together. The followed plane stays with its turn while the others are in view ahead of it. A plane joins when its turn starts and leaves when it ends.
- [x] **Speed shows work:** steady while a turn runs, faster for a moment after an event, still moving on while something is ahead, a slow glide when nothing runs, and a stop when disconnected. It is slow enough that the Earth is not crossed in a short time: flying once around takes minutes. The user first asked for Voyage's speeds, and found them too fast here.
- [x] **The camera can be moved as in Voyage:** drag to look around, scroll or pinch to zoom from close up to the whole Earth, and **R** or a double click to go back. The user asked for this on 24 December.
- [x] **Rest looks like rest.** After 90 seconds without work or a new story, the camera draws back until the whole Earth is in view, with the plane and the balloons still visible.

### What comes up

- [x] **Stories** are solid 3D headlines that float in the world, as in Voyage: they fly in from far ahead with a small named star for each part, stay before the planes, and are passed when a newer one comes. The one being shown stays whole and inside the picture, also when long. The user asked for this on 24 December, after seeing headlines fixed to the camera.
- [x] **Events** change the colour of the trails from the wing ends, by kind. A failure is a dark storm cloud that shakes it.
- [x] **File changes and failed commands say so** in a small label, and nothing else does, as the user chose for Kart.
- [x] **Commits** are hot-air balloons that stay. More changed lines make a larger one. The plane passes a new one soon after, even with nothing running, with confetti and "commit".
- [x] **Text after a turn** says how much is not committed yet, as in Kart, but at once and with nothing to fly through, as the user asked.
- [x] **A turn starts** with a full roll, trails in the plane's colour, a boost and "go!". The user asked for the roll on every message of theirs. The stream does not say who started a turn, so it also comes when an agent wakes up by itself. A turn that stops on an error trails smoke and tumbles in view.

### Shared behaviour

- [x] **Same replay as the other viewers**, with the same controls and keys. A replay does not disturb the live headlines and balloons.
- [x] **Load.** At most 30 frames a second, and it reaches that on the user's Mac.
- [x] **Easy to start.** The same `dev` and `show` commands as the other viewers, and the READMEs and docs index name it.
- [x] **Free to publish.** No outside assets.

## Constraints

- It reads the same stream and uses the same client, replay, controls and activity line. The server, the stream and the other viewers do not change.
- It uses nothing from `godot-kart/`, because Kart may still be deleted.

## Non-goals

Steering by hand, take-off and landing, real aerodynamics, night, sound, a map, exact geography, and keeping the flight after the window closes. Replays show no balloons, because Git changes are not saved.

Living docs changed: [README](../../../../../README.md), [简体中文](../../../../../README.zh-CN.md), [reference](../../../../../docs/reference.md), [Living Type](../../../../../clients/living-type/README.md), [docs index](../../../../README.md). New: Plane, `godot-plane/README.md`. Nothing is superseded.
