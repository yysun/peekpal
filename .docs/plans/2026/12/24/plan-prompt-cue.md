# Your prompt in place of "go!" in Plane

> Superseded on 24 December 2026: only Living Type shows messages by default, and `PEEKPAL_SHOW_MESSAGES` changes that. See [Your messages on screen](../../../../../docs/skill.md#your-messages-on-screen).

**Status:** on by default since 2026-12-24. The user promoted it the same day, before the planned week of use, so whether it helps is unverified. `PEEKPAL_PROMPT_CUE=0` turns it off. Built on branch `plane`.

- **Question:** does seeing the start of a message help tell several planes apart? Color only separates Claude from Codex.
- **Look again by 2026-12-31:** keep it if it helped more than once or twice in daily use. Otherwise delete `user.words`, `cue`, `clip`, `--prompt-cue` and `PEEKPAL_PROMPT_CUE`, and keep only the conclusion here.
- **Promise changed:** [req-agent-skill](../../../../reqs/2026/12/24/req-agent-skill.md) said prompts are never shown. It now allows the start of one in this cue.
- **Scope:** the skill's Plane only. The server, its stream and the other views do not change.
- **Measured 2026-12-24** on 190 typed Claude messages of this project: 158 would show, 10 are too short and 22 were withheld by the filter for progress text. The user hit that filter within minutes, so messages now have their own, which withholds only what looks like a credential. Another 55 were sent while Claude worked and are now covered too.
- **Alternative if it fails:** a short topic name that stays on each plane, since a prompt fades after 5 seconds.
