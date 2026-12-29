# Idle music on Mac and live web

Users confirmed on iPhone that quiet music makes a lull less distracting without losing the next update. Apply that behavior while watching the Mac app or the private live web viewer.

- [x] In all four Mac live views and the live browser, start at normal music gain. After two minutes with no active task fade to 50% of that gain, then after five minutes to 5%. Each fade takes five seconds. New work restores normal gain over five seconds from the current level, including during either fade.
- [x] Count live Codex and Claude Code tasks together. Stay at normal volume while any remains active, even with no headlines. Honor existing turn expiry. Idle snapshots, questions alone, gestures, changing views or tracks and reconnecting do not restart the clock. Loss of a feed alone does not signal a new task or completion.
- [x] Leave voice, effects, mute and saved controls alone. Keep web speech ducking, pause and hidden-tab silence, silent Mac replay, rotation, and normal volume for manual airshows. After a show follow current work. No idle fade for the public demo.
- [x] Deliver the live web bundle alongside source. Preserve the confirmed iPhone behavior with no second fade, new preference, protocol, network request or recording change.

Scope is Mac and private live web. The earlier suggestion of normal replay music conflicts with the existing silent replay contract in docs/guide.md. Keep replay silent. No deployment, release, Windows change or iPhone installation. Update README.md, README.zh-CN.md, docs/guide.md, web/README.md and Unreleased notes. No earlier document superseded. No blocking questions.
