# Optional local headlines

[Requirements](../../../../reqs/2026/12/24/req-skill-ollama.md) · [Plan](../../../../plans/2026/12/24/plan-skill-ollama.md) · [Checks](../../../../tests/test-skill-ollama.md) · [Viewer guide](../../../../../godot-views/README.md#local-headlines)

## Summary

The bottom row pairs transparent model and view selectors. Choose a local Ollama chat model to shorten filtered live commentary. Select **No Ollama** for the original text. Replay always uses the original.

## Verification

- Passed 58 unit tests, six terminal E2E cases, four packaged tests and the direct Plane E2E.
- The packaged launcher displayed synthetic progress and a local Gemma headline. Switching to Voyage reused one process. The model list included Gemma and Llama and excluded the installed embedding model.
- Verified that both pickers clear expanded playback across the four views. Confirmed placement visually in Plane.

## Notes

The model selection lasts for this window. Direct progress remains the fallback when inference fails. Model eligibility is checked again before sending commentary. Use a trusted local Ollama installation. No model is bundled or downloaded by the skill.

## Final verification review

VR risk: non-low — private commentary and dynamic model selection.
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete.

Verified both transparent selectors, explicit local inference, direct fallback, session attribution, model revalidation, stale response handling and original replay. The packaged launcher reused the same process across views. All 58 unit tests, four packaged tests, six terminal E2Es and the direct Plane E2E passed.
