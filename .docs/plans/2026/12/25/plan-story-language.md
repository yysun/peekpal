# Plan: a language for Ollama's stories

Requirement: [req-story-language](../../../../reqs/2026/12/25/req-story-language.md). Git base: `4098d4c`. Risk: low, one additive setting and one more input to the prompt.

## Decisions

- One setting, `headline_language`: `auto`, `en` or `zh`. It lives with the other settings for all projects, on a new Headlines page after Voice. The model stays in its own menu, per project.
- `Story.language_hint` already ends each request with a language line. A picked language replaces that line. Automatic sends the same bytes as today.
- Changed after the user tried it: the first version filtered topics by script, which cut four topics to one. Now the story on screen is sent and kept as it is. Only the project line is cleared on a change, as it is written once.
- Changed after the user tried it: the line at the end was not enough. `gemma4:e4b` copied English sentences, as the instructions also said to use the language of the latest request. With a picked language, those phrases name that language instead.

## Phased Tasks

### 1. Stories follow the setting

- [x] `common/settings.gd`: the default and its valid values.
- [x] `common/story.gd`: the picked language in the instructions and in the line at the end.
- [x] `common/ollama.gd`, `common/host.gd`: pass the setting on, keep it across a reset, and clear the project line on a change.
- [x] `common/settings_screen.gd`: the Headlines page.
- [x] Probe with the real `gemma4:e4b`: English messages with Chinese picked, and the other way round. If it ignores the line, change the instructions for a picked language only.

### 2. Checked and described

- [x] `skill-tests/ollama_test.gd`, `skill-tests/settings_test.gd`, `skill-tests/settings.test.mjs`.
- [x] `docs/skill.md`, `README.md`, `README.zh-CN.md`, `CHANGELOG.md`.
