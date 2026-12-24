# Tool labels, the plan, and messages under the planes

## Summary

- The shared log layer reports a short label with a tool and the steps of a plan, for any view. Claude's labels come from its own description, a file name or a search. Codex's come from the changed file or the start of the command.
- Plane shows each agent's latest message under its plane, with the tool label below it. Every view shows the current step under the activity line.
- Ollama writes only the headline and its topics. With a model on, the headline is always Ollama's.

## Verification

- All skill suites pass, including the story test with a real `gemma4:e4b`. New: the last test of `reader.test.mjs`, `signs()` in `motion_test.gd` and exits 32 to 40 of `ollama_test.gd`.
- The 444 real logs gave the same events as before, apart from the new labels and plans. This ran before the last fixes to the views and to the labels of connector tools.
- Seen in pictures of Plane and Living Type on made-up chats, with a message of 300 letters. Voyage and Kart were opened by tests, not looked at.
- Not checked: a day of use.

## Final review

> CR passed: no major findings
>
> VR passed: all acceptance criteria complete

## Notes

- Codex logs no plan, and names a tool only once it has finished.
- Rewriting labels as "Fixing …" was tried for an hour and removed: the user had asked for the message, not the wording.
