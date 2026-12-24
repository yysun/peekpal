# Kart checks

> **Commands superseded on 24 December 2026.** `clients/e2e.mjs` now checks the skill's views, with `npm run test:e2e -- kart` and `npm run show:godot -- kart`. Scenarios 1 and 2 describe the earlier check of the server's viewer, which no longer exists.

Kart uses the same check as Living Type and Voyage, `clients/e2e.mjs`: scenarios 1, 2 and 6. Scenarios 3 to 5 were run once by hand while building it, on temporary stand-in streams that are not kept.

1. **Shared viewer check.** Run `node clients/e2e.mjs --path clients/kart`. Expect `viewer check passed`: a replay of missed work, live work and a story arriving during it, going back an hour, and a server restart, with and without saved stories.
2. **Sample stories.** Run `npm run show:godot-kart`. Expect both headlines, whole and in front of the scenery, a red cube for the failed command, a ring of light, "go!" and a boost as the turn starts, a green cube with "1 file +1 −0" after the turn, one cup for the commit with confetti and "commit" as the car passes it, a small "edit" label for each file change, "command failed" in red for the failure, no label on other cubes, and the car rolling slowly once the work ends.
3. **Two agents.** On a stand-in stream, run a Claude and a Codex turn together. End the followed one with an error. Expect two cars, the spin-out in view, then a cut to the other car. Send a headline of over 70 letters and expect all of it inside the picture.
4. **Speeds and rest.** Sample the followed car's speed while work runs, after it ends with cubes ahead, with nothing running, and after a disconnect. Expect the speeds in the requirements. With a short `--linger`, expect the cars parked and the headline over the lawn.
5. **Replay controls.** On a stand-in history, move the replay forward, back and through many places quickly, pause, resume and go live. Expect the story of that moment each time, no movement of time while paused, and afterwards the live headline and the cups that were there before.
6. **Load.** With `--report=1` and one viewer open, expect 30 frames a second after the first two seconds.
