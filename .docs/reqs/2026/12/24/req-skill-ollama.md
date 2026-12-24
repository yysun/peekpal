# Optional local headlines for PeekPal

A developer watching long progress messages wants concise headlines without adding the PeekPal server. An explicit Ollama launch may shorten the same filtered commentary already shown. Direct commentary remains the default and immediate fallback.

- [ ] Two transparent dropdowns share the bottom row. The model dropdown switches between No Ollama and installed local chat models in place. Exclude embedding-only and cloud models. Switching off cancels pending work and restores the original immediately.
- [ ] Request Ollama through the packaged skill with or without a named view. Default launch makes no inference calls. Clearly identify an existing window's mode.
- [ ] Show the original immediately, then a short labeled local headline in any view. Keep session attribution, workspace filtering, token and cost data, and original replay. Switching views or seeking cannot trigger generation.
- [ ] Send only eligible displayed commentary plus fixed instructions to the selected local chat model. No raw log rows, extra project data, redirects, remote models, Node runtime or PeekPal server. Do not persist prompt or response in PeekPal.
- [ ] Keep one bounded asynchronous request. Drop stale results on newer text, withdrawal or account conflict. Failure or unusable output leaves the original visible.
- [ ] Exercise real local inference with synthetic commentary, package tests and regression suites.

No automatic pulls, background daemon management, stored preferences, new providers or CLI server changes. This supersedes the agent-skill exclusion of generated commentary only for explicit Ollama launches or picker selections. Update the skill instructions, viewer guide, setup guides and reference. No open questions.
