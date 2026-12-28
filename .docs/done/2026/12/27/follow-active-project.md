# Follow the active project

> Superseded in part: one window now shows all linked worktrees together and no longer moves between them. See [Follow projects](../../../../../docs/guide.md#follow-projects).
>
> Superseded in part: linked worktrees now share the main folder’s phone pairing. See [Share across linked worktrees](share-across-worktrees.md).

## Summary

One desktop window follows the latest eligible turn in Codex Desktop or Claude Code. The padlock beside **LIVE** keeps that window on a project while allowing new turns in linked Git worktrees. The project name shares the original activity animation on desktop and on the paired iPhone. Usage stays on the right.

## Verification

- On macOS with Godot 4.8 and Node 22.23.4, the desktop implementation passed 52 tests in `npm test`. One Windows-only test was skipped.
- After the iPhone changes, all four cases in `projects.test.mjs`, `phone-settings.test.mjs` and `phone-voice.test.mjs` passed. Fixtures covered both agents, account exclusions, a detached worktree, a separate clone, deferred switching, the animated header, disconnect and an older phone protocol.
- The final `npm run test:e2e` passed in Plane, Voyage, Kart and Living Type. Each view handled a failed command, retry, Git commit and turn completion.
- The signed iOS build passed signature verification. The exported pack showed idle and working labels for both agents in a headless check. The update launched on an iPhone 13 Pro Max and the Mac showed **iPhone connected** without pairing again. The visual previews were rendered on the Mac.

## Notes

The [desktop lock](../../../../../docs/guide.md#follow-projects) applies to a repository. [Phone sharing](../../../../../docs/iphone.md) applies to one folder. Moving to an unpaired worktree disconnects the phone. The header sends only the folder name and clears it on disconnect.

This delivery used standalone DD and GC. There was no separate VR verdict for this story. Native Windows behavior and the appearance of the header on the physical phone remain unverified.
