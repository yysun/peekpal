# End-to-end: shared voice server

Real PeekPal windows with the real Kokoro and Qwen installations, an isolated home and low volume. macOS, Apple silicon.

Trial lines, the same as in the comparison of 25 December 2026:

- All 39 tests pass, and the settings page now fits on smaller screens.
- The API returned a 404 because the config file was missing.
- Should I rebase this branch on main, or merge it as it is?
- 测试全部通过了，设置页面现在可以正常显示。
- Codex 发现了一个 API 兼容性问题，正在修改 host 文件。
- PeekPal 的语音功能已经提交到 feature 分支，还没有 push。

First sound is the time from the headline to the first sample given to the audio output.

1. **Delay.** One window, voice loaded. Read each trial line, waiting for the one before to end. Expect a median first sound of at most 1.5 s (Qwen) and 2.5 s (Kokoro), and each line played to its end.
2. **Shared.** Two windows, same voice. Expect one server process, both windows loaded, and each playing its own line.
3. **Outlives its starter.** Kill the window that started the server. Expect the other to go on reading with the same process.
4. **Leaves.** Kill the last window. Expect no server process and no socket within 30 s.
5. **Replace.** A new line halfway through a long one. Expect the new one next and nothing of the old one after it.
6. **No port.** While a server runs, expect it to hold no network socket.
7. **Off.** Reading off. Expect no server process.
