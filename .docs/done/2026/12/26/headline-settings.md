# Headline and voice settings, regrouped

## Summary

**Read aloud** moved from the Voice page to Headlines, which also shows who writes the headlines. Voice has only how they sound, for all projects. **V** now shows a short notice, and the language is disabled without a model.

Requirements: [req-headline-settings.md](../../../../reqs/2026/12/26/req-headline-settings.md) · Plan: [plan-headline-settings.md](../../../../plans/2026/12/26/plan-headline-settings.md)

## Verification

- `npm test`: 51 tests, 50 passed, 0 failed, 1 for Windows only. `npm run test:e2e`: 4 of 4 views passed.
- Pages and the notice were looked at as rendered in Plane on an M5 Mac.

## Notes

- For the pictures, Kokoro and Qwen were marked as installed and the iPhone button was shown by the test script. No real voice read and no phone was connected.
- Not run on Windows.
- The author reviewed the change, as it is low risk.

## Final VR result

- Headlines directly above Voice: **complete**. `speech.test.mjs`.
- Who writes, as text only: **complete**. `settings_test.gd`, with and without a model.
- Language disabled with No Ollama, choice still shown: **complete**. `settings_test.gd` and the rendered page.
- Read aloud on Headlines, its scope and **V** named, both agree: **complete**. `speech.test.mjs` and the rendered page.
- Voice rows, all for all projects: **complete**. Rendered page. `settings.gd` holds each of them.
- **V** shows the new state: **complete**. `speech.test.mjs` for the words, the rendered notice for its place.
- Nothing can read: row, page and notice absent: **complete**. `settings_test.gd`.
- Pages fit, saved format unchanged: **complete**. `settings_test.gd` measures the panel, the fullest Voice page was rendered, and `settings.gd` is untouched.

VR passed: all acceptance criteria complete

VR risk: low — one screen, reversible, no saved data changed
VR review round: 1; reviewer: not applicable
