Superseded by [phone-drag](plan-phone-drag.md).

# Phone gestures
Base 247fd6dbcff6df42780320dd1b2683a116518f0e. Exclude concurrent headline work including its docs/iphone.md hunk.

## Phased Tasks
### 1. Phone steering without losing camera controls
- [x] Handle native touches on the phone scene after GUI hit testing. Reuse speed steps and camera turn/zoom. Suppress duplicate emulated drag and accidental taps. Preserve Photo framing. Track an accepted gesture through release over controls, and suppress one-finger actions until all touches lift after camera use.
- [x] Add a smooth signed heading change around the current route normal with a bank. Keep formation and approaching events aligned. The existing bend caps accumulated angle and delays steering behind future events. Keep desktop autonomous.
- [x] Update docs/iphone.md and exercise through the headless phone scene with native touch events.
- [x] Run npm test, targeted phone scenarios and npm run test:e2e. Check left/right, repeat angle, home cancellation and camera isolation. Defer hardware feel and thresholds.

No one-way changes. Risks include gesture overlap, accidental activation after pinch, and a visual turn that never changes course. Check actual heading against an unsteered reference. Revert the local change to roll back.

Milestone 11b3622. Initial headless phone test passed. Balloon alignment passed in the full suite. The unchanged full retry passed 50 with Windows skipped. Both targeted phone cases and four desktop E2E cases passed.
