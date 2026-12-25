# Done: a language for Ollama's stories

## Summary

Settings have a **Headlines** page with **Language**: Automatic, English or Chinese, for all projects. With a language picked, the instructions to Ollama name it in every place and the request ends with a line in that language. The chats and the story on screen are sent as they are, and a change drops no topic. Automatic sends what it sent before.

Requirement: [req-story-language](../../../../reqs/2026/12/25/req-story-language.md). Plan: [plan-story-language](../../../../plans/2026/12/25/plan-story-language.md).

## Verification

- `npm test`: 47 passed, 1 skipped (Windows only). `npm run test:e2e`: 4 passed.
- `gemma4:e4b` with 12 recent English agent messages and Chinese picked, half with an English story on screen: no field in the wrong language. Before the stronger instructions, 4 of the 12 had one. With 3 Chinese messages and English picked: none.
- The page was checked in a screenshot. Not run on Windows, nor with another model.

VR passed: all acceptance criteria complete

## Notes

- The first version left out and dropped topics in the other language. In real use that cut four topics to one, so it was removed at the user's request.
- If the model translates a topic's name, it counts as a new topic and can push out the oldest one, as before with more than four.
- `npm run dev:godot` restarts the viewer on each save under `skills/`, which loses headlines still waiting. The installed viewer does not restart.
