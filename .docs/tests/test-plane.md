# Plane checks

> The idle view of the whole Earth and `--linger` are superseded by [Fly home and free flight](../reqs/2026/12/28/req-phone-autopilot.md): a quiet Plane stays in free flight.

> **Updated 25 December 2026.** Run `npm run test:e2e` to check all four views headlessly. The numbered scenarios below refer to the retired server viewer.

Scenarios 1 and 2 use the shared check, `clients/e2e.mjs`. Scenarios 3 to 8 were run by hand while building it, on a temporary stand-in stream that is not kept.

1. **Shared viewer check.** Run `node clients/e2e.mjs --path clients/plane`. Expect `viewer check passed`: a replay of missed work, live work and a story arriving during it, going back an hour, and a server restart, with and without saved stories.
2. **Sample stories.** Run `npm run show:godot-plane`. Expect both headlines to fly in and float ahead with their named stars, the first to be passed before the second comes, a full roll, trails in the plane's colour, "go!" and a boost as the turn starts, trails that change colour for each event, a storm cloud and a red "command failed", "edit" for file changes and no label for other events, a green text "1 file +1 −0" after the turn, a balloon with confetti and "commit", and then a slow glide.
3. **Several agents.** Run a Claude and two Codex turns together, and end the followed one with an error. Expect one orange and two blue planes in view, smoke and a tumble seen to the end, then the camera moving to a working plane. Send a headline of over 70 letters and expect all of it inside the picture.
4. **Speeds and rest.** Sample the followed plane's speed while work runs, with a balloon ahead after it, with nothing running and after a disconnect. With a short `--linger`, expect the whole Earth, the plane, the balloons and the headline in view, and a return when work starts.
5. **Replay controls.** Move a replay forward, back and through many places quickly, pause, resume and go live. Expect the story of that moment, and afterwards the live headline and balloons.
6. **Country names.** Fly for some minutes and rest at several places. Expect names that can be read, lie on the ground also where it slopes, and do not overlap. Trees, planes and clouds must not be painted.
7. **Camera.** Drag sideways, up and down, zoom in and out as far as it goes, drag with the whole Earth in view, and press **R** from each. Zoom in from the resting view. Expect the plane to stay in view when close, the camera never to enter the ground, and the headline to stay where it is in the world.
8. **Load.** With `--report=1`, expect 30 frames a second after the first two seconds.
9. **Route.** Start the viewer twice, then send events. Expect different places, a slight turn after an event, no flight through a mountain or a balloon, and every storm cloud met.
