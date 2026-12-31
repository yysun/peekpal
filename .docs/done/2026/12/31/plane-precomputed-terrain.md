# Precomputed Plane terrain

## Summary

Plane now loads one 947,084-byte compressed ArrayMesh. Land shading is seeded at build time. The live height map still guides flight, sea and tree placement. The guide covers regeneration.

## Verification

[Production timings and conditions](../../../tests/test-plane-precomputed-terrain.md) show a 305 ms improvement in median warm startup and 104 ms cold. Cold launch variance exceeds the observed gain.

AR risk: low — a reversible asset in the existing app package.
AR review round: 1; reviewer: not applicable

AR passed: no blocking architecture flaws

SA risk: low — shared scene, unchanged platform launchers.
SA review round: 1; reviewer: new

SA passed: no blocking scenario gaps

The independent reviewer suggested verifying original geometry and fresh Plane windows directly. All 128,403 vertex positions and normals matched the original in order, and all 20 launches reached Plane, first frame and watching 0.

CR risk: low — reviewed generator isolation, scene layers, material, packaging and test selection. The same resource loads on the shared scene path.
CR review round: 1; reviewer: not applicable

CR passed: no major findings

Two Godot 4.8 rebuilds were byte-identical. npm pack --dry-run included the mesh. A changed radius in an isolated copy failed the stale terrain check. GODOT set to the installed 4.8 binary, npm test passed all 27 selected tests with no skips. Test viewers exited and temporary data was removed.

VR risk: low — shared Godot path tested locally with native Windows left to CI as planned.
VR review round: 1; reviewer: not applicable

VR passed: all acceptance criteria complete

## Notes

No native Windows or physical iPhone run. No changes to GodotPal, GitPal or the production launcher.
