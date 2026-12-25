# Open the iPhone app on a Plane picture
## Summary
The iPhone app opens on a Plane picture instead of Godot's logo: an orange and a blue plane with stunt trails, the headline "Agents at work" with three topics, and each plane's message and tool label. `stage.sh` sets it for both the iOS launch screen and Godot's own splash. `build.sh` gives the launch image a name made from its contents. The Mac window keeps Godot's default splash.

## Verification
CR risk: low — build scripts and one image for the iPhone trial
CR review round: 1; reviewer: not applicable
CR passed: no major findings

There is no VR result. This was a small change without a requirements document or plan.

- Built, signed and installed on an iPhone 13 Pro Max with Godot 4.8. A screen recording of a relaunch shows the splash until the live scene starts, with no Godot logo.
- The first installed build still showed Godot's logo on the new background colour. Renaming the image removed it.
- The exported launch screen filled an iPhone 17 Pro simulator, in a stand-in app. Godot's library has no arm64 simulator build, so the full app did not run there.
- A second export into the same Xcode project renames the image correctly.
- The four packaging tests passed. The other suites were not run, because no viewer code changed.

## Notes
In the recording, plain blue shows for about 0.1 seconds before the picture fades in. The likely cause is that iOS still holds the old image files. A phone restart may clear it. That is untested.

The picture came from the real Plane scene in a temporary capture script, which was not kept. It is a sample, not live activity. The builds used the settings files from the previous phone build, so the later settings change was not part of the installed app. See the [iPhone guide](../../../../../docs/iphone.md).
