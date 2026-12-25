# Session music
Base b05e427. Reuse the synchronized mixer with only the session's tracks. Index 2 stays the show. Two tracks need a random start and alternation, a single track loops. Avoid a new persisted setting. Local reversible change.
## Phased Tasks
### 1. Complete the jazz score
- [x] Check and level the 16-bar Jazz Airshow loop against Airshow.
### 2. Keep the style through activity and view changes
- [ ] Select once per session, update the Plane mixer, engine and export tests and docs/skill.md.
- [ ] Verify both styles, resource loading, real switches and npm test.

AR risk: low — existing mixer and asset format, no new public contract.
AR review round: 1; reviewer: not applicable
AR passed: no blocking architecture flaws
Jazz Airshow measured 128 BPM and 30 seconds, -22.2 LUFS against -22.1 LUFS. Checked the join by ear.
