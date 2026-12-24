# Windows support

Base aa1fdcd501f12f6f210abbd6a186dc4d68a04819. Additive and removable, no one-way changes. Keep GitHub installation and the Mac launcher. No separate package. Use built-in Windows PowerShell 5.1 and .NET Framework to compile a small inventory executable inside the local cache. Godot runs it off the render thread, keeping the reader and timeline shared. No background service. Avoid shell interpolation, untrusted workspace executables and arbitrary paths from chat headers. Reject unsupported homes. Windows-only risks include file sharing, path conventions, runtime verification and window lifecycle.

## Phased Tasks
### 1. Launch and watch
- [x] Check official Windows zip against its published SHA512 and inspect binary names before implementing acquisition. Stop on mismatch.
- [x] Add live.ps1 with verified runtime, writable import, serialized launch, process identification, switching and status. Add ownership/link/file identity checks to Windows inventory and route session.gd to it. Keep both sources and all viewer functions per user clarification. Extend helper for flat Claude enumeration, README, private storage (current SID and restricted ACLs), and system winsqlite3 read-only fallback. Resolve Git from trusted installation paths. Keep the shared host and saved formats.
- [x] Add isolated Windows smoke coverage and portable checks for both path conventions, privacy, choices and shared replay. Update listed docs.
### 2. Verify
- [ ] TT run npm test and npm run test:skill, parse PowerShell and compile inventory.
- [ ] ET run test-windows-support.md. Record Windows-only evidence gaps if this Mac lacks a Windows host.

Milestone 066bd5b. Mac packaged scenes, protocol test, PowerShell parse and C# 5 compilation against .NET Framework 4.8 reference assemblies passed. Native run pending.
