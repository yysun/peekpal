# End-to-end: spoken headline timing

A real PeekPal host with the real Qwen and Ollama, an isolated home and no audible output. macOS, Apple silicon.

1. **First sound.** Open a window with Qwen on, wait 9 s, then append an agent message to a chat. Expect the first sound within 1.5 s of the headline, and sooner than with the old code.
2. **In step.** Append three messages at once while a headline is read. Expect the first line to play to its end, all headlines to show in order, and only the newest of those waiting to be read.
