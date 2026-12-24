# Live activity in Living Type

[Viewer](../../../../../clients/living-type/README.md) · [Event reference](../../../../../README.md#live-activity) · [Server delivery](live-activity.md)

## Summary

The Godot viewer now shows the activity events as text. A top line says what Claude or Codex is doing, with elapsed time, tokens, thinking and estimated cost. Finished tools, thinking and Git changes drift along the bottom into the past. The dust brightens during a turn. Story rendering is unchanged.

## Verification

- `node godot/e2e.mjs` against the real server showed the activity events, a story, a disconnect and a reconnect. An earlier run held 120 fps.
- A real Claude chat in progress showed its current action, elapsed time, tokens and cost.
- Two simulated hours never held more than 22 words on screen.

CR passed: no major findings (round 2, after abandoned turns were removed from the count)

## Notes

- No separate requirement or plan was written. The operator asked for this during the live activity story.
- Not yet seen with a real Codex chat, or with a real chat's Git change.
- A story with more than four workstreams could overlap the bottom line. The server keeps at most four.
