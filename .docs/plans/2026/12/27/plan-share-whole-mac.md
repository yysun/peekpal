# One pairing, relay and headline source for the whole Mac

Base 3446808. The `npm run dev` edits in `app/common/sites.gd`, `docs/guide.md`, `package.json` and `tests/dev.mjs` are a separate, uncommitted trial.

## Decisions

- **Choose a file instead of migrating.** The existing `iphone-`, `relay-` and `model-` files in `skills/` stay as they are. A helper returns the most recently saved file of a kind, or one fixed name if there is none. It accepts only the kind, 64 hex digits and `.json`. The fixed name is the hash of a constant, so it matches too. Equal times are settled by name. The Keychain account hashes the file's path, so a saved key stays readable without moving it, and a changed file time can only select another saved record.
- **Empty and unreadable files.** Skip a valid empty relay record, since in 5.0.0 it meant one folder only. An unreadable or non-private newest file ends the choice. It never falls through to an older one. Settings then says that the saved relay cannot be read and to check `~/.peekpal/skills`.
- **Headline source.** An empty newest `model-` file is not skipped. It means Agent messages was the last pick. `view-` files follow the same rule. `agent-` files stay per folder. Read the saved file or `--ollama` once, when the window opens, and hand the current model to the next scene when the window follows a turn, as the view already is. Today the flag is applied again on every return to the launch folder and would override a later pick. This part also runs on Windows, so the helper is not Mac-only.
- **Forget.** Clear every file of that kind, the one in use last, so a partial failure cannot revive an older one. For a relay, blank the record and erase that file's own Keychain entries. For the iPhone, delete the files and return to the fixed name. Report any failure.
- **Noticing a setup.** The open window polls for the file the helper would choose, not for one fixed path. It compares names, times and content without starting a program unless something changed.
- **Subtract.** Remove `shared_folder.gd`, `reader.shared`, `sites.project` and the states for a relay that belongs to another folder ("paused", "Return to the shared workspace").
- **Phone read key for a Node relay.** It is derived from the folder today. Derive it without the folder, under a new version label. A paired phone gets the new key on its next Wi-Fi connection, so relay viewing through a Node server fails until then. The old folder is not recoverable from the hashed name. The changelog says so.
- **Temporary setup sockets** from `authorize.sh` stay keyed by the folder it ran in. The window reads them for the folder it shows, as before, and then keeps that connection when it moves.
- **The lock.** It remembered the folder it was closed in, so it stuck when that worktree was deleted. It now remembers the Git folder all worktrees share, in `project_turns.gd`. The owner asked for this on 2026-12-27, after the design review.
- **Two windows.** The ports and the relay already let one window win and the others retry. Only the port message changes.

No one-way change: reverting restores folder-bound sharing with the same files. A connection first saved under the fixed name has to be made again after a revert. A 5.0.0 window left open can use another file, so the changelog asks people to close old windows.

Risk: someone who paired for one folder shares every followed project after updating. The owner accepted this. The changelog and dialog say it first. A folder left on Agent messages can likewise start using the model, which the changelog also says.

## Phased Tasks

### 1. One connection for the Mac
- [x] Add the file choice and use it in `pairing.gd` and `relay_access.gd`. Forget removes every iPhone pairing file.
- [x] Use the file choice for the headline source and the view in `host.gd`, and correct the comment in `choice.gd` that a model never gets another project's chats.
- [x] Remove the folder checks from `sites.gd`, `host.gd`, `settings_screen.gd`, `relay_approval.gd`, `session.gd` and `provision-sites.gd`. Delete `shared_folder.gd`.
- [x] Update the text in Settings (sharing and "applies to this project"), the pairing dialog and the port message.

- [x] Lock the repository in `project_turns.gd`.

### 2. Evidence
- [x] `tests/projects_test.gd`: pairing and relay survive a move to an unrelated project and back. With set file times: the newest file wins, an older live relay wins over a newer empty record, a non-private newest file ends the choice, and after Forget no older pairing, relay record or key is left. A locked window stays.
- [x] `tests/projects_test.gd`: a lock closed in a worktree follows main, a worktree made later, and main again after its own worktree is deleted. A clone stays out.
- [x] `tests/pairing_test.gd`: a window whose port is taken says another window is sharing, and starts listening once the port is free.
- [x] `tests/choice.test.mjs`: the last model, and an empty pick, apply in another project. So does the last view, unless one is named at launch.
- [x] `tests/projects_test.gd`: with `--ollama`, the model follows into another project, and a pick of Agent messages there holds after returning.
- [x] Update the relay and viewer fixtures that asserted folder-bound sharing.
- [x] Run a paired browser against a local relay while the window follows an unrelated project.

### 3. Guides
- [x] Update the living docs listed in the REQ. Say that the padlock belongs to one window, so an unlocked second window can take over sharing, and that a temporary `authorize.sh` grant lasts up to 24 hours for its folder.

## Verification record

AR risk: non-low — privacy across projects, saved credentials and revocation.
AR review round: 3; reviewer: reused.
AR passed: no blocking architecture flaws

Rounds 1 and 2 blocked on Forget leaving older relays usable, and on `--ollama` overriding a later pick. The lock and the view were added afterwards at the owner's request. The code review covered the design of the lock.

CR risk: non-low — privacy across projects, saved credentials and revocation.
CR review round: 2; reviewer: reused.
CR passed: no major findings

Round 1 had six findings that did not block. All are fixed. After round 2, one line was added on its suggestion: a relay Forget that cannot clear an older record leaves the current relay stopped. That failure has no test.

VR risk: non-low — privacy across projects, saved credentials and revocation.
VR review round: 3; reviewer: reused.
VR passed: all acceptance criteria complete
