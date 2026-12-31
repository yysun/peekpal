# Precompute Plane terrain

Base f99a3dac09b73d16099a9dc682d7d385d5501db1. Reversible asset and source changes only. A previous Mac prototype established ArrayMesh loading feasibility. The shared Plane scene also runs on iPhone. Leave its packaging and controls alone.

## Phased Tasks

### 1. Ship a static land surface

- [x] Move the current triangulation to a headless generator under tests, reusing Earth map, terrain and color functions. Bake a seeded Godot 4.8 resource from an isolated copy. Verify repeat generation and package inclusion.
- [x] Load the asset in app/plane/earth.gd with the same material and layers. Exercise the real scene and compare to regenerated geometry with tolerance for platform math. Document refresh in docs/guide.md.
- [x] Run npm test and verify the Mac production scenarios. Use shared Godot tests for Windows coverage pending native CI. Keep workspaces disposable and close only test processes.

Implementation de83daf. Verified package inclusion, repeat builds, original geometry, stale mesh detection, 27 selected tests and 20 real Mac launches. Native Windows pending.
