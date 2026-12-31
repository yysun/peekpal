# Dev import reuse

Base 21388ca646f0a18500a78fa39b6def0195a1890e. Preserve unrelated working edits including the guide introduction.

## Phased Tasks

### 1. Preserve imports across private viewer copies

- [x] Probe within two minutes on isolated Mac data. Establish three baseline times and confirm a copied Godot import loads with an edited script. Stop if paths bind it to the old copy.
- [x] In tests/dev.mjs and a local helper, keep temporary stages. Cache only generated import data under PeekPal's platform cache per checkout. Key by engine identity and staged inputs including sidecars, excluding ordinary script body edits. Rebuild on other changes. Publish successful imports atomically, tolerate competing writers and avoid unbounded copies on ordinary edits. No migration, delete cache to reset.
- [x] Add cross-platform regression coverage in tests/dev.test.mjs including changed bytes, removed inputs, failure recovery and isolated copies. Update docs/guide.md.
- [x] Run npm test and the dev-import-reuse scenarios. Windows uses the same logic and native paths, local verification on macOS with Windows execution deferred to CI.

## Implementation

Unrelated working edits landed separately as 97a04b3 during planning. The launcher milestone 0e0e44c passed the selected Mac tests and isolated readiness, reload and recovery checks. Native Windows execution pending.
