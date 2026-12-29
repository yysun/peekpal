# Live web volume controls

The off-channel preset rule is superseded by [live slider activation](req-live-slider-auto-on.md).

Listeners want spoken updates clear above music and engine noise. Device volume changes all three together.

- [x] In the live viewer's existing speaker panel, adjust Music, Voice and Effects independently from 0% to 100%. Show readable labels, percentages and one-tap on/off controls. Support touch, keyboard, narrow and desktop layouts. Keep Escape and outside dismissal.
- [x] Preserve existing selections and default each level to 100% of its current mix. New listeners start with all three channels off. Moving an off channel's slider never enables it. Turning a channel off and back on retains the chosen level.
- [x] Remember levels separately in this browser for this site. Invalid values fall back to normal and blocked storage still works for this visit. Zero silences the channel. Voice at zero stops speech requests and ducking. Raising it while selected listens for fresh lines only.
- [x] Changing positive levels updates playing audio without restarting tracks, losing speech position or changing another channel. Keep music idle fades, speech ducking, manual shows, mute, pause, background silence, autoplay recovery and one iOS output path.
- [x] Ship the rebuilt private viewer. Leave the public demo, audio assets, server protocol, Mac and native iPhone playback unchanged.

Update README.md, README.zh-CN.md, web/README.md, docs/remote.zh-CN.md, in-view help and Unreleased notes. No superseded documents or blocking questions. No deployment, release or remote push.
