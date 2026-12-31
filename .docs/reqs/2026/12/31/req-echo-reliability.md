# Reliable Echo and shared speech

A person returning to PeekPal should hear an acknowledgment before the next headline even after idle or while another viewer speaks. Preserve workspace and account checks, privacy filtering, intentional cancellation, and equivalent Codex and Claude behavior.

- [ ] Preload only an eligible selected local Ollama model on restore and selection. Send no conversation in preloads. Bound cold loading separately from the eight seconds for Echo, including after idle. A failure, cancellation or model change must release the queue without stale speech.
- [ ] Share scheduling across Windows and Mac. A queued line keeps its place beyond 12 seconds while another viewer speaks. Distinguish waiting, synthesis and playback with bounded failure handling. Cancellation and disconnect affect only their own viewer.
- [ ] Both platforms bound hung load and generation, retire idle servers, and allow a fresh server after failure. Preserve per-user access, private audio and existing platform transports.
- [ ] Accept attributed Chinese observations and questions across supported greeting separators, including 已经 and 正在. Reject assistant progress or promises, including disguised first-person claims. Keep language and sensitive-content checks.
- [ ] Deliver every eligible burst item once in order across fast input, slow generation and active speech. Keep repeated lines. Preserve explicit stop, privacy, withdrawal, settings and project boundaries. Do not silently replace eligible same-chat Echo requests.
- [ ] Update the guide and changelog. The living guide covers spoken headlines and local models. No document is superseded.

No new settings, remote model requests, runtime downloads, or changes to replay semantics. No open product decisions.
