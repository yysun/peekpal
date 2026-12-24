# Optional local headlines
Base 96dd32d. One reversible skill-only change. Close the window and relaunch normally to roll back. No migrations or breaking removals.

## Phased Tasks

### 1. Establish local feasibility
- [x] Within two minutes send one synthetic progress line to installed gemma4:e4b at 127.0.0.1:11434/api/chat using bounded nonstreaming JSON. Check local tags and show metadata for installed chat and embedding models. Require identifiable local chat models and a usable short response or revisit the plan.

### 2. Share one live narrator
- [x] User added a model picker. Place two transparent pickers on one bottom row, per the updated layout request. Discover local chat models via tags and show on explicit interaction or --ollama launch only. Exclude remote and embedding entries. Default to No Ollama, use gemma4:e4b for --ollama. On selection cancel stale work, restore direct text, and optionally summarize current live text. No persisted choice.
- [x] Parse --ollama at launch. Keep one window per project and home. Report the actual mode and explain how to relaunch if needed. Wire a common Godot HTTPRequest to filtered live narration, fixed loopback only, no redirects. Bound time and response size. Coalesce changes and apply only the latest valid result. Preserve original session prefix and replay. Keep defaults untouched.
- [x] Add packaged tests and update English and Chinese setup, command reference, shared resource guide, viewer guide and skill. Validate a packaged launch with synthetic logs and real local inference. Run unit, packaged project and terminal tests plus direct Plane E2E.

Risks include stale model answers, extra resource use, and misleading summaries. Keep generated output labeled, optional and ephemeral. Only use synthetic data in inference checks.

AR passed on the expanded picker scope. Probe produced JSON with a short headline in under five seconds. Both installed chat models advertise completion. The embedding model does not.

Milestones 6dfe393 and 5164403 passed targeted checks. The latter moves the pickers to a transparent row and rechecks model locality before each chat. Passed 58 units, four packaged tests including live Ollama with synthetic commentary, six terminal E2Es and the direct Plane E2E. The packaged launch with --ollama recognized one isolated session and logged one local headline across Plane and Voyage in the same process. The 960 × 540 preview showed both selectors alongside expanded playback.
