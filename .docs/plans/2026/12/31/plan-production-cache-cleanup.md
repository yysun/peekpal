# Production cache cleanup

Base 340d07deceffb7ed8a2a36dcf52215eeb213c7d7. Only disposable, recognizable app copies may be removed. Earlier launchers cannot register, so never adopt unmarked builds for deletion. No data migration.

## Phased Tasks

### 1. Protect viewers through handoff and retirement

- [x] In app/scripts/viewer-copy.mjs publish a private directory of per-launch reservations inside each new managed build. Pin before use, including before cold publication. Pass a unique token from live.mjs to the viewer. In common/host.gd the viewer renames its own pending record to include its PID. Workspace logs may be shared by a late starter and a retry and cannot identify the right reservation. First verify the rename on an isolated Mac Godot project within one minute, stop if unsupported. Leave ambiguous starts protected even on interruption. Use last launch time for retention.
- [x] On new launches conservatively check stale PIDs and retain all unknowns. Claim only an empty reservation directory with atomic nonrecursive rmdir. This excludes racing reservations without a global lock. A launcher losing that race must use a fresh complete copy, including if retirement stalls. Only the rmdir winner may move a claimed path. Use a separate unique path for a fallback launch during a stall. Rename claimed builds to unique quarantine before recursive removal. Leave failures isolated, retry when safe. Never follow cache symlinks or remove arbitrary folders.
- [x] Add shared tests for retention, concurrency, cleanup errors, interrupted starts and isolation. Cover handoff through launcher tests including a late first viewer and a same-workspace retry with a different token, update the guide and changelog. Run npm test plus isolated Mac production scenarios. Native Windows execution is deferred to CI, including its launcher check.

## Milestones

- 4395d7c implemented viewer-owned reservations and cleanup. The headless rename probe succeeded, followed by a successful Mac production trial. Selected tests passed 121 with seven native Windows skips.
- bba20d7 added a marker outside retired payloads and released reservations on definite pre-launch failures. The affected tests passed 24 with two native Windows skips. Repeated the Mac trial successfully.
