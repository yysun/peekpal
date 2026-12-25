# Tests: a language for Ollama's stories

1. **Automatic is as before.** With no setting saved, the request to Ollama equals the recorded one (`skill-tests/story.test.mjs`).
2. **Picked language wins.** Messages in Chinese and English picked: the request asks for English. Messages in English and Chinese picked: it asks for Chinese.
3. **Change in a running window.** With four English topics on screen, pick Chinese. All four stay and no request goes out. The next request holds the headline and all four as they are. A meaningful reply changes the topics it names, keeps the others and brings a Chinese project line.
4. **Settings.** Click **Chinese** on the Headlines page. It is lit, reaches the narrator at once, survives a model change and a restart. **Reset to defaults** brings back Automatic. A bad saved value reads as Automatic.
5. **Real model.** With `gemma4:e4b`, recent real agent messages come back in the picked language, with a story in the other one on screen.
