# Request readback
Base e4dc4560b9153dc58326abceb81efe22f3a9019c. Reversible desktop change. No migration. Budget one interruptible local generation per eligible idle request, no retries. Shared GPU contention remains possible.
## Phased Tasks
### 1. Hear a request without delaying progress
- [x] Carry complete filtered text up to 2048 characters privately from agent_log through session, separate from public events. Test both sources and end constraints.
- [x] Reuse story_server model validation and HTTP transport with independent prompt, strict short receipt validation and cancellation. Use isolated stub responses for deterministic tests, no live AI service.
- [x] In host use transient local presentation and desktop-only speech with chat voice. Cancel on invalidation and priority changes. Use existing Plane, Voyage and Living Type headline renderers and gold user color. Clear outgoing private visuals on withdrawal.
- [x] Update guides, READMEs and changelog. Run npm test and the isolated story scenarios. No public contract changes.

Skip ambiguous batches instead of reconstructing order across logs. Keep only a single eligible start or follow-up and no competing progress.

The restart fixture assumed that follow-ups could never call a model. Check the new separate receipt call, retaining the startup, tool-only, agent context and cache guarantees. A stale acknowledgment must disappear when progress arrives even if the agent summary fails. A 960 × 600 viewer check exposed Voyage clipping the acknowledgment, so limit its line width.

## Local milestones
- acbd348 added readbacks. Focused fixture passed. Selected tests found restart assumptions and a signal connection regression.
- 3d7ae29 restored the signal connection and interrupted visible receipts on progress. All four choice/readback checks passed. The Voyage recheck showed the full line.
- f19ab62 separated receipt and story expectations in the restart fixture. The focused restart test passed.
