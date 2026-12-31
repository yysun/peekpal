# Adaptive voice
Reduce the delay before a spoken headline without losing the protection against gaps. Apply the same behavior to Qwen and Kokoro on Mac and Windows, including the Windows timing work already in progress.

- [ ] Both desktops use steady generation speed to start earlier when startup was slow. Keep a reserve when generation is uneven. Complete short lines play promptly. Cancellation, retry and new lines cannot inherit previous timing.
- [ ] Both local engines can serve each desktop. On Windows, recognize an optional complete Kokoro installation and use the existing local voice service with separate engine identities. Preserve Qwen, system fallback, voice choice, privacy and shared service behavior. Do not install models in the user's profile.
- [ ] Relay on either desktop starts with the same buffered line and bounded overlap for both engines. Preserve listener checks, foreground and locked speech, direct pairing, cancellation and the existing phone and server protocol. No new phone build, deployment or settings migration.
- [ ] Exercise both Codex and Claude after translation. Verify timing, playback and voice routing with fixtures, real Windows Qwen and isolated Windows Kokoro where available. Report hardware and dependency limits. Update both READMEs, guides, web instructions, settings guidance, changelog and docs index.

No prior document is superseded. Extends Windows Relay's pacing to both desktops. No changes to project selection, agent readers, direct transport or system narration. No open product decisions.
