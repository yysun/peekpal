# Dev import reuse

## Summary

PeekPal's development launcher restores generated files into private app copies on Mac and Windows. One disposable cache per checkout took 43 MB on the benchmark Mac. Competing launches can each import if the cache is busy.

## Verification

Mac arm64, Node 22.23.4, Godot 4.8 stable. Timed Node spawn to first headless watching count in isolated homes with a logging GODOT wrapper. No time for npm startup, engine download or window drawing is included. Sandbox certificate errors contaminated the preliminary runs, so both comparisons ran outside the sandbox.

| Runs | Milliseconds | Imports per run |
|---|---|---|
| Original | 3400, 4167, 4085 | 1 |
| First launch with empty cache | 5953 | 1 |
| New watcher with cache | 1206, 1091, 1060 | 0 |
| Script save to edited viewer ready | 1567 | 0 |
| Texture replacement to ready | 4292 | 1 |
| Relaunch after clearing cache | 3653 | 1 |

Median warm startup fell 73%. Cold runs varied. The checkout stayed clean and test processes and files were removed. npm test with GODOT set passed the shared regression test for current scripts, invalidation, failed and damaged imports and overlapping stages. The native Windows watcher test skipped on Mac.

AR risk: low — reversible dev-only cache using existing platform paths.
AR review round: 1; reviewer: not applicable

AR passed: no blocking architecture flaws

SA risk: low — private stages isolate viewer lifetimes.
SA review round: 1; reviewer: new

SA passed: no blocking scenario gaps

The independent review identified zero-exit imports reporting errors. The launcher reports them and declines to cache the result.

CR risk: low — only the dev path changed. Reviewed failed publication, competing launches and recovery against tests and the guide.
CR review round: 1; reviewer: not applicable

CR passed: no major findings

VR risk: low — shared code covered locally, native Windows evidence pending as planned.
VR review round: 1; reviewer: not applicable

VR passed: all acceptance criteria complete

## Notes

Windows CI still needs to exercise the native viewer. No change to the distributed launcher, GodotPal or GitPal.
