# Selective desktop packaging

Base fcf285115d391ac74962449ec45669786691097f. Reversible PeekPal-only change. The prior prototype exercised resolveEngine, embedded scenes and raw JPEGs on Mac. The new risk is retaining a complete runnable copy independently of npm.

## Phased Tasks

### 1. Make the app self-contained

- [x] Use the original GLBs and color map to generate two compressed self-contained Godot scenes in an isolated copy. Load these in Kart. Load Voyage JPEG files directly without imports, preserving normal resource loading when imported or exported. Add parity checks and exercise all views from a clean, unimported app.
### 2. Protect viewer resources

- [x] In the production launcher use GodotPal resolveEngine and a PeekPal-owned cache keyed by app contents. Copy regular files from a clean snapshot, reject links, exclude editor data and publish by atomic rename. Never mutate a published version or delete a version in use. Keep Windows helper builds outside. Document cache space and manual cleanup with windows closed. No migration.
- [x] Replace import-specific assertions with no-import, failed preparation/retry, simultaneous launch, upgrade and cleanup coverage. Keep focus, account, session and verified-engine guarantees. Update the guide and changelog.
- [x] Run npm test, check actual packed contents, and execute the production scenarios. Native Windows execution is for Windows CI. Verify shared logic locally and extend the Windows test for npm cleanup.

## Milestones

- bdaf03c baked both scenes, verified against imported originals, and exercised unimported views.
- 0485a4c added the independent viewer copy. The nine selected files passed on Mac with two native Windows skips. The running window switched views and retained helpers after install removal.
- 2a35807 retained normal texture loading in imported development projects. All 15 affected checks passed. The cleanup scenario passed again on the final package.
