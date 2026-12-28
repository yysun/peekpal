# Share across linked worktrees

> Superseded by [one pairing, relay and headline source for the whole Mac](share-whole-mac.md).

## Summary

The desktop window already followed new turns into linked Git worktrees, but the iPhone pairing and the relay were saved per exact folder. Moving to a worktree therefore disconnected the phone and paused the browser. The owner chose to let linked worktrees share through the main folder.

- `app/common/shared_folder.gd` picks the folder whose pairing and relay a workspace uses. The reader keeps it as `shared`. Sessions, stories, replay and view choices still use the exact folder.
- Git must list the worktree under the same repository. A clone, a folder that copies a worktree's `.git` pointer, a bare repository and a subfolder missing from the main folder share only under their own path.
- A worktree with its own saved pairing or relay keeps it until it is forgotten. No saved file changes format or moves.
- Stop and Forget now apply to the main folder and every worktree that shares through it.

## Verification

On macOS with Godot 4.8 and Node 22.23.4:

- `npm test`: 55 passed and one Windows-only test was skipped. `projects.test.mjs` now covers the shared pairing and relay, a nested folder, a clone, a copied pointer and a worktree with its own relay.
- `web/relay`: 8 passed, including the headless desktop, phone and relay flow. `web/viewer`: 63 passed.
- `npm run test:e2e`: passed in Plane, Voyage, Kart and Living Type.
- With sample chats and a local relay, a new Claude Code turn in a linked worktree reached an already paired browser through the main folder's relay. The feed stayed live.

## Notes

- Not tried on a real iPhone or a private Site. The phone reconnects briefly when the window changes folder.
- Two windows on one repository can now compete for the relay and the iPhone ports. The second relay publisher shows **Another window is sharing**.
- There was no REQ, plan or independent review for this fix, so there is no VR result.
