# Plane sounds on desktop and iPhone

The engine competed with the score during work. Lowering the whole effects slider also hid the short sounds. Plane now sets motor gain to 0.14 and wind gain to 0.28 independently, keeping the existing volume controls.

The first stunt sound blended into the wind. The slide whistle now starts with the requested stunt, including a queued tap. Space plays it once for the formation. Automatic stunts and the airshow keep their engine and wind.

The arrival sound could come tens of seconds after the request. The rising flourish now acknowledges **Fly home** or **H** immediately, even on a quick restart. **Fly on** and arrival are silent. A commit gets a chime and a message gets a rising double pop.

## Verification

- The packaged viewer and paired phone tests passed with the new timing. They cover replay, repeated starts, queued stunts, automatic moves and volume controls.
- The final signed build passed the exported audio check for all four clips and both scores. It launched on an iPhone 13 Pro Max and reconnected to the Mac. The final home clip was checked in the exported pack. Speaker listening for that revision remains unconfirmed.
