# Turn on live web audio from the slider

The owner saw a headline and a full Voice slider but heard silence because the channel was off. The iPhone lets the listener adjust a level directly.

- [x] Moving Music, Voice or Effects to any positive value enables just that channel in the live viewer. On always shows a positive level, including 100%. Off always shows 0% in the thumb, percentage and accessible value. Adjusting an active level leaves the stream running.
- [x] Zero turns the channel off and stops Voice requests. Raising Voice listens for fresh speech. Icon mute remembers the last positive level for unmute, falling back to 100% when none exists. Restore saved choices without treating page load as a gesture. New viewers start silent. Keep working when browser storage or autoplay is blocked.
- [x] Finish the corrected live web viewer and commit it locally. Leave native apps, public demo behavior and relay protocol unchanged. Version 31 was deployed before the correction. The owner subsequently narrowed this step to web viewer and commit.

Only an explicit adjustment authorizes starting a muted channel. The owner’s screenshot of On at 0% and Off at 100% supersedes the earlier independent switch display. Treat saved zero or a saved mute as Off without starting speech. No new storage format, dependency, public push or release. Supersedes the off-channel preset rule of live-web-volume-controls. Update web/README.md, docs/remote.zh-CN.md, live help and CHANGELOG.md. No open questions.
