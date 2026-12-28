# Plane frame rates on iPhone and in the browser

## Summary

The iPhone and browser target 60 FPS during activity and 30 FPS after 30 quiet seconds. The Mac stays at 30 FPS to leave GPU capacity for Ollama. The phone update keeps the existing pairing. The private Site update changes only the viewer HTML.

## Verification

- **iPhone.** Installed and launched the signed Godot 4.8 build on an iPhone 13 Pro Max. A fresh report from the connected app recorded 3,598 frames in 60.004 seconds, averaging 59.96 FPS. The headless phone test verified the idle cap and wake on touch and work.
- **Browser.** On a 120 Hz display the built viewer drew about 60 FPS, settled to 29.9–30 FPS during standby, then returned to 59.6–60.2 FPS when work resumed. The timed flight used a local relay fixture. Private Site version 13 served the full expected viewer, manifest and icons. Owner-only access and an advancing live feed were confirmed.
- **Desktop.** No desktop files changed. The shared Godot project still specifies 30 FPS. Only the phone entry point overrides it at runtime.
- **Regression checks.** All 74 viewer, 8 relay and 4 targeted phone tests passed with no skips.

## Notes

The first launch ended before the app wrote a fresh report. The measurement above came from the second launch. The physical phone's idle frame rate and long-term battery use were not measured. No release tag or public demo deployment.
