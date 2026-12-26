# Phone gestures

## Summary
One finger controls speed and heading. Two fingers orbit and zoom. Photo keeps one-finger framing. The existing ± controls stay through the device trial.

## Verification
Godot 4.8 headless on macOS, Node 22.23.4. Tested an isolated copy of 11b3622. The first full run and package retry exited 33 on the final desktop mute check. That can mean a nonzero peak or an empty capture. The earlier revision failed a different check, figure-eight framing. Neither cause was established. No assertions were changed for the passing rerun.

AR risk: non-low — touch handling spans flight, camera and existing controls.
AR review round: 2; reviewer: reused
AR passed: no blocking architecture flaws

CR risk: non-low — gesture handling changes camera controls, route geometry and interactions with live events.
CR review round: 1; reviewer: reused
CR passed: no major findings

VR risk: non-low — touch recognition, camera motion and route changes share the phone scene.
VR review round: 1; reviewer: reused

1. Complete. Native swipes change one speed step offline and live. The ± buttons and indicator remain.
2. Complete. Heading checks confirm smooth 20° turns, two swipes totaling 40°, and balloon alignment. Steering cancels Fly home. Speed changes preserve it.
3. Complete. Two-finger camera controls, staggered releases, crossing a button, canceled gestures, taps, Photo and desktop regressions passed.

All plan tasks complete. The desktop package test also failed on the base revision. The unchanged full retry passed 50 with one Windows skip. Both phone tests and all four desktop E2E tests passed. Device feel remains unverified by request.

VR passed: all acceptance criteria complete

## Notes
On the iPhone, try short and diagonal swipes, pinch around the plane, then steer during Fly home. Check for accidental stunts or button presses before reconsidering ±.
