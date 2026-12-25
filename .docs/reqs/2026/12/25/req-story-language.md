# A language for Ollama's stories

Asked for on 25 December 2026: a setting for which language Ollama uses. The same day the user asked for it to be part of headline settings, not Ollama settings.

## Problem

Ollama writes the headline, topics and project line in the language of your latest message. Someone who types to agents in one language and wants to read, or hear, headlines in another cannot say so. Only the request itself shows demand.

## Outcome

The user picks a language once, and Ollama's stories come in it in every project, whatever language the chats use. Someone who never touches the setting notices no change.

## Acceptance

- [x] Settings have a **Headlines** page with **Language**: **Automatic**, **English** and **Chinese**. The page says that the choice is for headlines written by Ollama. Automatic is the default and behaves as before: the request sent to Ollama is unchanged.
- [x] With English or Chinese picked, Ollama is told to write the headline, project line and topics in that language, even when the messages are in the other one. Codex and Claude Code chats behave the same.
- [x] A change applies from the next update, without a restart, a new Ollama request or loss of what is on screen.
- [x] A change drops no topic. Ollama gets the chats and the story on screen as they are and is only asked to answer in the picked language. A topic changes language when Ollama next updates it. The project line, written only once, is asked for again.
- [x] The choice holds for all projects and the next window. A bad saved value falls back to Automatic, and **Reset to defaults** restores Automatic.
- [x] The settings screen still fits, by mouse and by keyboard.

## Constraints

- An agent's question stays word for word in its own language, as promised in the Skill guide.
- The saved setting is one more name in `settings.json`. Older versions ignore and keep it.

- Ollama gets its context as it is. Asked for by the user on 25 December 2026, after a first version left out and dropped topics in the other language, which cut four topics to one.
- The language is an instruction. A small model can still miss it now and then.

## Non-goals

- Other languages. The voices read only English and Mandarin. More can be added to the list once someone needs one.
- Translating what is already on screen, agents' own progress lines with **No Ollama**, your messages, or the PeekPal interface.
- A separate language per project.

## Documents

- Rules that change: [Skill](../../../../../docs/skill.md) (Local headlines, Settings), both READMEs.
- Superseded: none. "Languages" was a non-goal of [the settings screen](req-settings.md) and is now asked for, for Ollama only.
