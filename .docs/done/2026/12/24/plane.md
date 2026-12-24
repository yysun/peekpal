# Plane

[Requirements](../../../../reqs/2026/12/24/req-plane.md) · [Plan and evidence](../../../../plans/2026/12/24/plan-plane.md) · [Checks](../../../../tests/test-plane.md) · [Living doc](../../../../../clients/plane/README.md)

## Summary

A fourth viewer shows live work as a flight around a small round Earth. Turns are cartoon planes in a loose formation whose wing trails change colour with each event. Failures are storm clouds, commits are hot-air balloons, and stories are solid 3D headlines. When nothing happens, the camera draws back to show the whole Earth. It is only watched. The server, the stream and the other viewers are unchanged.

## Verification

- 58 of 58 unit tests and 6 of 6 terminal E2E cases passed, and so did `node godot/e2e.mjs --path godot-plane`. All were run again on the final version.
- Pictures of scripted runs were checked: one turn with a failure and a commit, three agents with an error stop, resting and waking, a full trip, and a replay.

CR risk: low — a separate viewer that nothing else depends on
CR review round: 1; reviewer: not applicable
CR fixed: hurrying after old rings following a replay, a rejoining plane left behind the camera; rerun result passed

### Final verification review

VR risk: low — a separate viewer that nothing else depends on
VR review round: 8, after the floating headlines, country names, the roll, the camera controls, the slower flight, the coloured trails, the painted names and the random route; reviewer: not applicable

- **It flies itself:** there is no input for steering. Claude's plane was orange and Codex's blue.
- **It looks like flying:** the plane banked, climbed and dived after events, with the camera close behind.
- **Earth:** all seven continents were recognisable in six views in daylight.
- **Route:** 12 simulated flights of 5,000 units were all different and passed 35 to 53 of the 65 different names each. Mountains stayed at least 8.5 units below and old balloons at least 13.8 away. In two flights in the viewer, all 8 storm clouds and 8 balloons were reached.
- **Country names:** all 66 names lie on land (Antarctica has two). A script found no overlaps between their places. They followed the slopes and were read in pictures of a flight and of the resting view.
- **Formation:** one orange and two blue planes were in view together. They joined from the side and left when their turns ended.
- **Speeds:** 6.2 working and up to 8.4 with many events, so flying once around, about 1,500 units, takes three to four minutes. A balloon was passed 4 seconds after its commit. Idle is 0.8.
- **Camera:** scripted mouse and key events turned it all the way round, above and below the plane, zoomed from close up to the whole Earth, turned the Earth, and went back with R each time, also from the resting view. Pinch and double click use the same code of Voyage and were not tried here.
- **Rest:** the whole Earth, the plane, six balloons and the headline were in view, and the camera returned when a turn started. This was run with a wait of 4 seconds. The default of 90 is the same code with another number.
- **Stories:** headlines flew in, floated ahead and were passed when the next one came. One with 122 letters stayed inside a 16:9 picture for a whole trip.
- **Events and labels:** trail colours by kind, a storm cloud with "command failed" in red, "edit" for file changes, and no words for others.
- **Commits and files:** balloons in three sizes, passed with confetti and "commit". "3 files +120 −40" showed at once above the plane.
- **Start and error:** a full roll, coloured trails, "go!" and a boost at the start. An error stop trailed smoke and tumbled before the camera moved on.
- **Replay:** moving through 40 places, pausing, resuming and going live showed the right story, and the live headline and both balloons were there afterwards.
- **Load:** 30 frames a second after the first second at 1600 × 900 on an M5, connected to the real server.
- **Easy to start:** `dev:godot-plane` and `show:godot-plane`, both READMEs, the reference and the docs index. A fresh copy ran without an import.
- **Free to publish:** everything is drawn in code.

VR passed: all acceptance criteria complete

## Notes

- **Seen live only in part:** the real server delivered this project's story and a running turn. Trail colours, turns of the route, balloons, the error stop and the rest view were seen with scripted events only.
- `dev:godot-plane` was started by the user.
- In a window as high as it is wide, a very long headline does not fit.
- **Unproven:** nobody has yet chosen Plane or Kart over Voyage in daily work. To undo Plane, delete `godot-plane/` and its links.
- Plane, Kart and Voyage now have similar main scenes. No bug has yet needed the same fix in all of them.
