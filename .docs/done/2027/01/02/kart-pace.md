# Kart pace experiment

**Decision on January 2, 2027.** Retire `backup/kart-slow` and keep Kart’s current speed and camera. The slower ride delayed the commit celebration by 2.53 seconds. The trial was too short to establish whether it made Kart more comfortable to watch during a workday.

## What the trial showed

On December 24, 2026, two 20-second Godot 4.8 recordings at 1920 × 1080 used the same synthetic events. The trial compared baseline `4e04bca` with candidate `98dda9b`. The original results were recorded in `138dba6`.

| Measure | Baseline | Candidate |
| --- | ---: | ---: |
| Cruise target (units/s) | 20.5 | 12 |
| Catch-up target (units/s) | 17 | 10 |
| Idle roll (units/s) | 2.5 | 1.5 |
| Cruise target at full boost (units/s) | 29.5 | 15 |
| Moving camera field of view | 68–77° | 60–63° |
| Time from turn end to reaching the commit cup | 3.57 s | 6.10 s |

The narrower camera made a three-line headline overlap the activity row. Moving the headline from 30 to 35 units ahead cleared the row at both sampled times. Drift, failure reactions, parking, replay and reconnect still worked.

## What to reuse

Kart places event cubes a fixed distance ahead and reacts on impact. Slowing the kart can delay the visible failure reaction too. The trial measured the cup delay only.

If camera motion distracts users, compare a 3° boost swing with the current 9° while keeping the 68° base view and driving speeds unchanged. Check long headlines on bends and straights at the usual window size.
