# Tool labels, the plan, and a sweep for each message

## Summary

- The shared log layer reports a short label with a tool and the steps of a plan, for any view. Claude's labels come from its own description, a file name or a search. Codex's come from the changed file or the start of the command.
- Plane shows the tool label under the plane, and light crosses its headline for each new message. Every view shows the current step under the activity line.
- Ollama writes only the headline and its topics. With a model on, the headline is always Ollama's.

## Verification

- All skill suites pass, including the story test with a real `gemma4:e4b`. New: the last test of `reader.test.mjs`, `signs()` in `motion_test.gd` and exits 32 to 40 of `ollama_test.gd`.
- The 444 real logs gave the same events as before, apart from the new labels and plans. This ran before the last fixes to the views and to the labels of connector tools.
- Seen in pictures of Plane and Living Type on made-up chats. Voyage and Kart were opened by tests, not looked at.
- Not checked: a day of use.

## Final review

> CR passed: no major findings
>
> VR passed: all acceptance criteria complete

The sweep, and taking the agent's message out from under the plane, came after this review at the user's request. They are small changes to Plane alone and were checked by the author, the suites and a picture.

## Notes

- Codex logs no plan, and names a tool only once it has finished.
- Rewriting labels as "Fixing …" was tried for an hour and removed: the user had asked for the message, not the wording.
