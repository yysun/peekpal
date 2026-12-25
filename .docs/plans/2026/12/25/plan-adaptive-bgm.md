# Adaptive BGM
Base dce969c919f63cd905d8ee1bb42aa068c3a3b09f. Local reversible Plane change. No one-way changes.
Keep the existing synchronized player, original indexes and 1.875 s fade. Randomize each pool without replacement, retaining its selection across brief interruptions. Count time in the active mood and rotate after a track duration. Different tempos can clash during blends. Check a recorded transition. Extra silent streams cost decoding time, so verify headless playback first.

## Phased Tasks
### 1. Confirm playback and prepare loops
- [x] Probe seven looping streams including Side Street in a temporary headless project within one minute. Require sound past the short loop and on the longer stream.
- [x] Prepare level-matched Ogg tracks and check seams.
### 2. Rotate the score
- [x] Implement in plane/music.gd, extend engine and export checks, and update docs/skill.md.
- [x] Run npm test and the adaptive BGM spec.

AR risk: low — localized reversible mix, no persistent changes.
AR review round: 1; reviewer: not applicable
AR passed: no blocking architecture flaws

Godot 4.8 headless at 29.9 s yielded peaks 0.045 and 0.186 after crossing 30 s on short and long tracks respectively. Checked loop joins and matched levels to Idle and Working.
Asset milestone 7413ec6. Loop and level checks passed.

The user asked to keep the existing music and Side Street. Preserve all four source files unchanged. Apply Side Street’s 6.5 dB level correction during playback so the original recording stays intact. AR round 2, low risk, local review. AR passed: no blocking architecture flaws

Playback milestone 39d1f91. Godot 4.8 engine, motion, imported tracks and suite passed. See done note for capture reruns.

Mixed-style rotation superseded by [session music](../../../../reqs/2026/12/25/req-session-music.md).
