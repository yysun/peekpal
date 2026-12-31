# Startup splash

A cold Plane launch can look frozen for ten seconds during graphics setup. People retry while the first launch is still working. A spinner inside Godot alone can stall too.

- [x] Show a responsive branded native progress window on new packaged and dev desktop launches before engine setup, through first usable graphics. Skip focus requests and headless runs.
- [x] Report real work only, including runtime download, verification, import, graphics, workspace connection and active Ollama and Qwen startup. Show outstanding work unobtrusively in the viewer. Never wait for optional models to reveal the viewer.
- [x] Preserve normal confirmation, errors, privacy, settings and restart behavior. No stranded helper on completion, failure or owner exit. Native UI failure must allow launch.
- [x] Support macOS and Windows x64 with system tools. Verify Mac locally and supply Windows PC checks for the user. No Windows CI.
- [x] Respect saved or newly minimized startup. Dismiss when ready even with rendering suspended. Restore normally.

No changes to GitPal, model installation, session selection or editor locations. No time estimates. No previous specification superseded.
