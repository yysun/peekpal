# Plane speed and airflow across viewers

## Summary

Desktop, iPhone and HTML share the same flight targets. Idle moves at 15% of working speed. Airshow accelerates to 1.5 times working speed over 1.5 seconds and eases back over two seconds. The wider camera, longer wingtip trails and stronger engine and wind sounds last through the final stunt.

Continuous streaks distracted from the aircraft even at lower opacity. Streaks now start ahead of the lead plane’s nose and fade away after a brief acceleration or descent. Steady work, level idle flight, flying home and the gaps between tricks stay clear.

| Cue | Duration | Streaks | Peak opacity |
|---|---:|---:|---:|
| Work starts | 0.8 s | 4 | 12% |
| Airshow starts | 1.2 s | 8 | 30% |
| Loop, outside loop, final dive of a double loop or twisted loop | 0.7 s | 8 | 30% |
| Hammerhead descent | 0.8 s | 8 | 30% |
| Spiral dive | 1.2 s | 8 | 30% |
| Full iPhone dive | While held | 20 | 55% |

Solo and group stunts use the same descent cues. Automated bursts start at least eight seconds apart. Starting Airshow explicitly takes priority and restarts that interval. A skipped cue never plays late. Tilt and drag keep continuous dive feedback independent of the timer. The failed-command crosswind stays separate.

## Verification

- Godot ran all 32 stunts with their original durations and pauses. In one full run, nose streaks were visible for about 4.7 seconds out of 162.4 seconds of scheduled flight. The in-app browser showed clear cruise, a launch burst and clear flight again while Airshow continued.
- The browser airflow test simulation cycled the stunt list through all 32 starting positions at 30 and 60 FPS. Streaks appeared for 3.93–5.20 seconds per show, with zero visible frames in the gaps.
- The phone scene on the Mac showed four streaks as work began and eight at Airshow launch. Headless checks at 30 and 60 FPS confirmed the burst durations within one frame. Full dives held twenty streaks at 55% opacity across idle, work, show and manual flight.
- The signed update installed on the iPhone 13 Pro Max, launched and reconnected. Private Site version 17 served the expected viewer, manifest and icons. Access remained owner-only and the feed advanced.
- Passed 55 native and integration tests, 79 browser tests, 8 relay tests and 4 end-to-end tests. The Windows-only check was skipped on macOS.

## Notes

Desktop stays capped at 30 FPS. Phone and browser keep their 60 FPS active and 30 FPS idle caps. The phone’s frame report predated this build, so there is no fresh device FPS measurement. No public deployment or release tag.
