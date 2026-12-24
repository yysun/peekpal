# Windows support

Base aa1fdcd501f12f6f210abbd6a186dc4d68a04819. Additive and removable, no one-way changes. Keep GitHub installation and the Mac launcher. No separate package. Use built-in Windows PowerShell 5.1 and .NET Framework to compile a small inventory executable inside the local cache. Godot runs it off the render thread, keeping the reader and timeline shared. No background service. Avoid shell interpolation, untrusted workspace executables and arbitrary paths from chat headers. Reject unsupported homes. Windows-only risks include file sharing, path conventions, runtime verification and window lifecycle.

## Phased Tasks
### 1. Launch and watch
- [x] Check official Windows zip against its published SHA512 and inspect binary names before implementing acquisition. Stop on mismatch.
- [x] Add live.ps1 with verified runtime, writable import, serialized launch, process identification, switching and status. Add ownership/link/file identity checks to Windows inventory and route session.gd to it. Keep both sources and all viewer functions per user clarification. Extend helper for flat Claude enumeration, README, private storage (current SID and restricted ACLs), and system winsqlite3 read-only fallback. Resolve Git from trusted installation paths. Keep the shared host and saved formats.
- [x] Add isolated Windows smoke coverage and portable checks for both path conventions, privacy, choices and shared replay. Update listed docs.
### 2. Verify
- [x] TT run npm test and npm run test:skill, parse PowerShell and compile inventory.
- [ ] ET run test-windows-support.md. Record Windows-only evidence gaps if this Mac lacks a Windows host.

Milestone 066bd5b. Mac packaged scenes, protocol test, PowerShell parse and C# 5 compilation against .NET Framework 4.8 reference assemblies passed. Native run pending.

Milestone d347e1a. PowerShell 7.5.4 on macOS fetched and verified the Windows archive via runtime.ps1, reused its extracted executable and rejected a corrupt copy. C# 5 compiled against .NET Framework 4.8 references. Node 22.23.4 and Godot 4.8 passed 60 server and 34 skill tests and all four macOS E2E views. The Windows-only smoke test skipped.

AR risk: non-low — native execution and session permissions.
AR review round: 2; reviewer: reused
AR passed: no blocking architecture flaws

CR risk: non-low — Windows runtime, session privacy and private storage.
CR review round: 2; reviewer: reused
CR fixed: checked atomic story replacement and a conflicting chat behind the junction fixture; rerun result passed

VR risk: non-low — Windows launch and private session handling.
VR review round: 1; reviewer: reused
VR incomplete: native Windows launch, privacy controls and viewer functionality require execution on Windows x64.

ET scenario 3 passed. No Windows host available for scenarios 1, 2, 4 and 5. Resume with node --test skill-tests/windows.test.mjs in Windows PowerShell and complete the manual scenarios before marking AC1–3 verified. GitHub installation remains unchanged. No push or release.

Launcher superseded: `scripts/live.mjs` and `scripts/runtime.mjs` replace `live.sh`, `runtime.sh`, `live.ps1` and `runtime.ps1` on both systems, and the skill needs Node.js 18 or later. The native Windows run is still pending.
