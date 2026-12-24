# Voyage

23 December 2026 · Story `voyage`

> **Reconstructed on 23 December 2026, after the work was done**, from the chats, commits and code at `aa71fd5`. Nobody approved this text before the work. No plan or test spec was written, then or now. The [README](../../../../../clients/voyage/README.md) describes current behaviour.

The operator liked [Living Type](req-living-type.md) and wanted to keep its timing and reactions, but asked for a 3D viewer that was "more interesting and creative, all about visual effect". Two gaps came up along the way: Git changes were hard to notice, and 3D text should be an object you can turn back to, not "a screen print".

## Acceptance

- [x] **It flies itself.** Events move the ship. Nobody has to steer, so it works on a second monitor.
- [x] **Events are stars.** Each finished tool or thought grows from a distant point and passes the ship. Stars have no words. Repeats of one kind share a star.
- [x] **Stories are places.** Dust gathers into a solid 3D headline ahead, with a small named star for each part. Later stories leave it behind on the way, where it can be seen again.
- [x] **Every live story keeps a place** while the viewer is open. When several arrive at once, the newest is shown and the others are placed along the way.
- [x] **Git is visible.** Uncommitted lines circle the ship as green dust. Commits become planets that stay. Changed lines pick one of three kinds, and the colour is random from five, never the same twice in a row. Arrival is always green.
- [x] **Failure in proportion.** A failed command is a small red star. Only a turn stopped by an error or limit shakes the ship and sends a red ring.
- [x] **Free camera.** Drag, zoom and return home. Left alone, it swings gently and differently on each pass.
- [x] **Rest looks like rest.** When work ends, engines and trails dim even if the ship is still catching up. After 30 seconds without work or a new story, the ship passes the last headline in about 6 seconds and then drifts. The headline stays passed after a reconnect.
- [x] **Same replay as Living Type.** A replay is a journey of its own, and live continues where it was.
- [x] **Load.** It draws at most 30 frames a second.

## How the idea changed

```mermaid
flowchart LR
  A["Event Horizon<br>black hole, built"] --> B["Walking figure<br>concept art"]
  B --> C["Bright painted meadow<br>concept art"]
  C --> D["Car or plane<br>concept art"]
  D --> E["Spaceship<br>Voyage"]
```

- **Event Horizon** was committed (`05f636e`), then removed when Voyage replaced it (`debff0d`).
- **The walk** introduced the ideas that lasted: a journey that moves by itself, stories as milestones, and all of them kept.
- **The meadow** looked good, but its text had to become 3D objects along the road, seen again by turning and zooming. A walking person is hard to animate from every angle, so the operator suggested a vehicle.
- **The spaceship** matched the dark 2D version and made events natural as stars.

## Design decisions

| Decision | Reason |
|---|---|
| Heavy sans-serif headline | The serif in Event Horizon felt "too old school". |
| Story parts show only their names | The column of text beside the headline was hard to read. What changed and what is still open are therefore not shown here. |
| Tools and thoughts have no words | "Tool events are too much", and the top line already names the running tool. |
| No star ring around headlines | It crossed the title, had no labels, and was padded with filler stars. |
| Planet cut-offs at 40 and 200 lines | They split this project's first 48 commits into thirds. |
| Planet colours avoid strong orange, blue, red and violet | Those mean Claude, Codex, failure and thinking. |
| The last headline is released | Only a newer story used to release it, so it stayed ahead forever after the last chat. |

## Constraints and non-goals

Voyage reads the same stream as Living Type and shares its client, replay, controls and activity line. The journey is not saved: closing or restarting the viewer clears it. Replays have no planets, because Git changes are not saved.

Supersedes Event Horizon, which had no requirements of its own.
