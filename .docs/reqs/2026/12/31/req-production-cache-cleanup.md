# Automatic production cache cleanup

Each distinct production build keeps about 38 MB indefinitely. Reclaim unused copies on macOS and Windows without disrupting detached windows.

- [x] On new production launches keep the current and most recently used other build, plus all builds used within seven days. Reclaim older unused managed builds.
- [x] Protect every running and starting viewer, including concurrent starts in different workspaces, multiple viewers per build and a delayed PID. Uncertain use must prevent removal. An exited viewer must not pin a build forever when its death can be established.
- [x] Failures of cleanup must not prevent launch or leave a partly deleted launchable copy. Limit removal to managed production cache data. Skip links, unknown directories and legacy builds without ownership records.
- [x] Preserve window reuse, launch checks and independence from npm. No background service, development cache changes, user data changes, GodotPal or GitPal edits.

Update docs/guide.md and CHANGELOG.md. The selective packaging record is historical. No superseded spec or open decisions.
