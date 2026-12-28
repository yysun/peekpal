# Accurate agent status

## Problem

PeekPal says "Claude finished" when Claude ends a reply, even while a helper it started still works. In 257 Claude chats over 14 days, 179 of 208 background helpers outlived the reply that started them. The line also says "using a tool" while a question form waits, and "stopped early" when a usage limit ended the turn (58 rows).

## Outcome

The status line answers one question: is it working, does it need me, or is it done?

## Acceptance criteria

- [ ] A Claude turn stays open while a helper it started or resumed in the background runs. The line says "working with a helper" once Claude itself rests.
- [ ] Helpers belong to the chat. One that outlives a turn, because you sent a new message, also holds the next turn open.
- [ ] The turn ends once, after the last helper has reported and Claude has read and answered the report, also when the report arrives just before Claude's answer. Its length and tool count cover the whole turn, and each helper counts once.
- [ ] A helper that failed shows as failed. A stopped helper that Claude does not answer cannot hold a resting turn open.
- [ ] A new message, an interruption or an error still ends the turn at once.
- [ ] While a form blocks the agent, the line says "waiting for you". An agent that goes on working beside its question keeps its working status. Once no turn is live, an open question reads "waiting for you" until it is cleared.
- [ ] A turn ended by a usage limit says "hit its usage limit". Other errors still say "stopped early".
- [ ] The four desktop views, replay, the iPhone app over Wi-Fi and the web viewer agree. Relays, phones and open web pages from before this change keep working with their old wording.
- [ ] No helper text, agent id, error text or question leaves the reader.
- [ ] Codex behaves as before, except for the wording of an open question after its turn.

## Constraints

Translate log differences in the reader. No new settings and no saved state. The 15-minute quiet rule stays.

## Non-goals

Background shell commands (24 of 407 never report an end) and permission prompts (no marker in the log). What helpers do inside. Codex helpers: 0 of 1,354 Codex turns ended while one ran. Codex usage limits: no marker found in its log. Remote viewing on the iPhone through a relay carries no activity line, so it keeps its wording.

Changes the rules in `docs/guide.md`, "What you see" and "Questions in Plane". Extends [live activity](../23/req-live-activity.md).
