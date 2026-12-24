# Local stories from Claude Code and Codex chats

[Usage](../../../../../README.md) · [Living Type viewer](../../../../../clients/living-type/README.md) · [Live project stories requirements](../../../../reqs/2026/12/16/req-live-project-stories.md)

## Summary

`peekpal serve` writes stories with `gemma4:e4b` through Ollama on 127.0.0.1. The Codex narrator, its evidence tool server and its output schema are removed. The server follows Claude Code chats alongside Codex Desktop chats and merges both into one story per project.

- A model call needs new words in this project's chats. Tool activity and other projects never reach the model, and they no longer use up the 20-second pause between calls.
- The model returns a headline and one or two workstreams. Code merges them, so unchanged workstreams keep their exact words. The screen holds four.
- `godot/` adds Living Type, a text-only viewer of the same `/stories` stream. Changed sentences break into light and land as the new ones. There is no hero image, by the operator's choice.

## Verification

No REQ, plan, formal CR or VR was recorded for this work. These checks ran on 23 December 2026 with Node 22.23.4 and Godot 4.8 on an Apple M5.

- 25 of 25 unit tests and 3 of 3 terminal E2E cases passed with a stand-in for Ollama.
- The real server with real Ollama turned the last turn of a copied Claude Code chat into a story in 2.8 s, and again in 3.0 s after the Codex code was removed.
- The real server also published two stories from a chat that was still in progress.
- Living Type connected to the real server, showed a story with Chinese text, and reconnected after a restart. It ran at about 120 fps.
- Replaying one chat through both installed models, `gemma4:e4b` gave specific names. `llama3.2:3b` filled gaps with lines such as "Check and maintain".

## Notes

- Live updates stay on, by the operator's decision. Mid-task messages can produce trivial stories. Both stories from the live chat described debugging steps.
- Claude Code does not save every mid-task update as chat text, so a story is only dependable when a turn finishes.
- The model can misstate facts. It first reported files as removed from disk when the chat said they were kept. Copying a supporting quote before writing corrected that case. Other errors remain possible.
- A Claude turn belongs to the folder it started in. Work done in another folder during that turn is still credited to the first one.
- Living Type has not been seen with a full multi-workstream story from real chats. The three-column layout was checked with sample stories.
