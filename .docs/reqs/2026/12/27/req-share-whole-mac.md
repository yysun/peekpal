# One pairing, relay and headline source for the whole Mac

The desktop window follows the newest turn into any project, but the iPhone pairing and the relay are saved per folder. Each time the window follows a turn elsewhere, the owner's phone and browser drop and look broken. The owner decided on 2026-12-27 that the phone and browser show whatever the Mac window shows, with one pairing and one relay per Mac, knowing that every project the window follows can then appear on them.

The headline source has the same problem. It is saved per folder, so a window that follows a turn into a new worktree falls back to **Agent messages** and looks as if it lost the Ollama setting. The owner decided the same day that the last pick applies to every project, knowing that every project's chats then go to the chosen local model.

## Acceptance

- [x] An iPhone paired and a relay connected from any folder keep working when the window follows a turn into any other project. Both show the project the window shows. A short reconnect is fine.
- [x] A window started in any folder uses the same pairing and relay. Nobody pairs or connects again after updating: the pairing and the relay last saved on this Mac carry over, with its key in Keychain and its Stop choice.
- [x] Stop, Start and Forget apply to the whole Mac. After Forget, no earlier folder's pairing, relay or saved key is left, for this version or 5.0.0.
- [x] The locked window still leaves out other projects, so neither viewer gets them. The lock holds the Git repository: the main folder and all its worktrees (the same subfolder of each, if PeekPal was opened in one), wherever the padlock was clicked, including worktrees made later and after the current one is deleted. Account checks, message settings and the filter for what leaves the Mac are unchanged.
- [x] The last headline source picked on this Mac, a local model or **Agent messages**, applies in every project the window follows and in every new window. Saved stories stay separate per project and account, and only models that run on this Mac are offered. `--ollama` still applies to its own window and is not saved.
- [x] No setting is saved per project. The view last picked in the menu also applies everywhere, and a view named at launch still wins for its window. The owner asked for this on 2026-12-27.
- [x] With two windows open, one shares. The other says so without asking for a Stop that would end both, and takes over when the first closes.
- [x] Settings, the pairing dialog and the guides say that sharing covers every project the window shows, and that the padlock limits it.
- [x] No saved file changes format or moves, so PeekPal 5.0.0 can still read what it saved itself.

## Scope

No change to the phone protocol, the relay server, the Sites Worker or the iPhone app. No new setting. The saved story and the agent that worked last stay per project, as they record work and are not settings. No release and no push. The uncommitted `npm run dev` trial stays out.

Supersedes [Share across linked worktrees](../../../../done/2026/12/27/share-across-worktrees.md), and the per-workspace rules in [remember-relay](req-remember-relay.md), [auto-sites](req-auto-sites.md) and [iPhone sharing](../25/req-iphone-sharing.md). Changes the rules in README.md, README.zh-CN.md, docs/iphone.md, docs/guide.md, docs/remote.zh-CN.md, web/README.md, web/relay/README.md, web/relay/SITES.md, skills/peekpal/SKILL.md, CHANGELOG.md and .docs/README.md.
