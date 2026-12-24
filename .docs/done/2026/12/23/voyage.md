# Voyage

> **Reconstructed on 23 December 2026, after the work was done**, from the chats, commits and code. Results from earlier runs are marked as reported then.

[Viewer](../../../../../clients/voyage/README.md) · [Requirements](../../../../reqs/2026/12/23/req-voyage.md)

## Summary

Voyage shows the live stream as a space flight: events are stars, stories are 3D headlines and commits are planets. It replaced Event Horizon, a black hole viewer.

| Commit | Change |
|---|---|
| `05f636e` | Event Horizon, the first 3D viewer |
| `debff0d` | Voyage replaces it |
| `96885b0`, `38366c9` | Quiet stars, named story parts, small red failures |
| `8a98205` | Project description moves to the top line |
| `d12db1b` | 30 FPS cap |
| `bb9b34c` | Varied camera, engines and trails dim after work |
| `1f4df1e` | The ship passes the last headline once chats go quiet |
| `2428d5d` | Star ring removed, screenshots retaken |
| `aa71fd5` | Three kinds of planets in five colours |

## Verification

- **Run for this note, at `aa71fd5`:** `node godot/e2e.mjs --path godot-space` ended with `viewer check passed`. It covers the same connection, replay and restart cases as [Living Type](living-type.md).
- **Read in the code for this note:** the star, story, planet, failure, camera, rest and frame cap rules in the requirements.
- **Reported then:** headlines, stars, all three planets and all five colours were checked in rendered pictures. The camera passed a three-minute simulation, including drag, zoom and reset. The last headline was passed and stayed gone after a reconnect. The frame cap cut GPU use by about 45% in a side-by-side run.

The viewer check has no window and does not test planets, the camera or passing the last headline. Nothing was rendered for this note.

No formal CR or VR was recorded. The requirement boxes were ticked from the evidence above.

## Notes

- The code that keeps older headlines apart was simplified in `38366c9`. No later check of the look-back and zoomed-out views was found.
- No record was found of anyone seeing a planet from a real commit since the three kinds were added.
- A saved change under `godot-space/`, including a branch merge, restarts a viewer started with `npm run dev:godot-space`. That clears the journey, planets included.
- The folders of Event Horizon and an unfinished walking prototype were moved to the Trash. Event Horizon is also in Git history. The prototype was never committed.
