# Living Type

23 December 2026 · Story `living-type`

> **Reconstructed on 23 December 2026, after the work was done**, from the chats, commits and code at `aa71fd5`. Nobody approved this text before the work. No plan or test spec was written, then or now. The [README](../../../../../clients/living-type/README.md) describes current behaviour.

`peekpal watch` prints stories in a terminal. The operator wanted to see the same stream as "a really unique and stunning visualization": no hero image, only text and its animation.

## Acceptance

- [x] **Text is the picture.** A story shows as a headline with its workstreams below. A changed sentence breaks into particles that land as the new one.
- [x] **Settled text stays still.** Only passages that changed, moved or were resized are rewritten.
- [x] **Live activity.** The top line says what Claude or Codex is doing, with elapsed time, tokens, thinking and estimated cost. Finished tools, thinking and Git changes drift along the bottom. The dust brightens during work.
- [x] **Calm top line.** Its letters arrive again only when the subject changes. Each activity stays at least two seconds.
- [x] **Living title.** A light crosses the headline while someone is working now, and never during a replay.
- [x] **Project description.** It is not under the headline. It takes the top line for 8 seconds with each new headline, once nothing is running and a "finished" line has had about 6 seconds.
- [x] **Replay.** The viewer replays what was missed since the last visit, then goes live. Centered controls go back an hour, a day or a week. The [usage history requirements](req-usage-history.md) hold the detailed rules.
- [x] **Connection.** It shows when the server is gone, keeps the last story, and reconnects by itself.
- [x] **Load.** It draws at most 30 frames a second.

## Design decisions

| Decision | Reason |
|---|---|
| Small text stays at 19 | Larger text filled the space under the headline and felt "too busy". 22 was tried in the old layout, then the operator chose 19. |
| Headline lines sit closer together | Requested with the return to 19, so two lines read as one title. |
| The light on the title is strong | The first version was "too subtle". |
| Replay is decided in the viewer | The operator called it "an UI thing". The server only needs a start time. |
| The description left the headline | It says nearly the same thing under every headline, to someone who already knows the project. |
| 30 frames a second | The viewers kept the GPU busy beside the local model, and the operator was worried about power, memory and fan noise. |

## Constraints and non-goals

The viewer reads the existing `/stories` stream and never starts narration. It follows one project. Replays have no Git changes, because the server does not save them.

## Related records

[Local stories](../../../../done/2026/12/23/local-stories.md) delivered the first version. [Live activity in Living Type](../../../../done/2026/12/23/living-type-activity.md) and [usage history](../../../../done/2026/12/23/usage-history.md) extended it. [Voyage](req-voyage.md) shares its client, replay, controls and activity line. Nothing is superseded.
