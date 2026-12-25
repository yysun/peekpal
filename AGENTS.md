# PeekPal development

Treat Codex and Claude Code as equal sources of workspace activity. Translate differences in their log formats at the reader boundary. After translation, use one path for display, message settings, privacy, pairing and streaming. Preserve the reader’s existing workspace and account checks. Test the same user-visible behavior with fixtures from both sources.

## Test window cleanup

Run Godot headless when the check does not need a visible window. Track the processes each test starts and close its temporary windows on success, failure, timeout or cancellation. Verify cleanup before reporting completion. Leave the user's live viewer and unrelated development sessions running. Never quit every Godot process by name.
