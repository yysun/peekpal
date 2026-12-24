# PeekPal · Live project stories

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

16 December 2026 · Story `live-project-stories`

Superseded in part by [local stories](../../../../done/2026/12/23/local-stories.md). Evidence now includes Claude Code chats, and narration runs on local Ollama whenever `serve` runs.

**One screen, one large project card, one story writing itself live.** Someone working across several Codex chats currently has to scan the grid and connect updates. A glance at a second monitor should reveal what the project is trying to achieve, what just changed and why it matters.

## What the viewer sees

- [ ] **Live typewriting is the main experience.** As new work unfolds, the actual story appears progressively at a readable pace with a visible writing position. Animating a title above a static summary fails this requirement.
- [ ] Keep settled text still. Type only the new passage, without restarting at each refresh, replaying on return or moving unrelated stories. When work goes quiet, leave the last meaningful development readable.
- [ ] Give the entire screen to one project at a time. Keep **all of its current workstreams visible together**. A viewer at the second monitor never has to scroll, select a tab or wait for another stream to appear. Show no other project, even in a sidebar, ticker or footer.
- [ ] Use the monitor's width for the shared project explanation and the evidence behind each stream. Give each stream a stable place for its latest development. When one updates, the others stay readable in place. Shorten the copy before sacrificing legibility or hiding a stream.
- [ ] Structure each story with a clear headline, short context, a visual that helps explain the change, and a distinct place for live writing. Match the visual to the evidence, such as a before-and-after comparison, a timeline or a diagram of related work. Never invent measurements, relationships or completion percentages.
- [ ] When following several projects, present their cards one after another, hands-free. Let a passage finish and remain readable before moving on. Keep following offscreen projects. On return, show their current story without replaying old typing.
- [ ] AI identifies streams by the goal behind the work. Combine related developments across sessions and separate unrelated goals within one session. Keep recognizable stream names as the story evolves. Never merge unrelated projects because their folder names match.
- [ ] Explain the project to someone who just looked up and has never read the chats. Establish what the project helps people do, what got in the way, how the workstreams connect and what the latest development changes for them. Explain what remains uncertain. Routine activity must not displace a meaningful outcome.
- [ ] Make the writing the visual focus. Use typography, spacing, color and motion without requiring hero images or project artwork. A dashboard of task tiles, charts, counters or status rows fails even if the labels animate.
- [ ] If updates overlap, keep the active sentence readable and let every affected story catch up. Stop obsolete claims when evidence changes. Show important corrections and warnings immediately. With Reduce Motion or a screen reader, provide the complete update without character-by-character playback.

## Acceptance example

Replay two projects with overlapping updates. In PeekPal, two chats investigate clipped warnings while another explores how to connect related work. The viewer sees both threads of that story on one large PeekPal card. A second project receives a test result offscreen.

The readability story types out that the English warning now fits but the Chinese warning is still clipped. New evidence confirms both warnings fit, with one body still shortened. The update keeps that qualification. A later documentation acknowledgement leaves the result in place. Repeated observations add no text.

- [ ] Using the [matched card samples](#sample-evidence), show at a glance that shortened stories fell from six of seven to one of seven at the same width. The viewer can distinguish this comparison from the live check of warning visibility.
- [ ] On a full-screen second monitor, show PeekPal's parallel work, storytelling, readability and model choice together. While a new sentence types into one stream, the viewer can still read what changed in each of the other three. Four is a test case, not a stream limit.
- [ ] In a hands-free second-monitor trial, look away during an update, then identify the project, which stream changed and the remaining caveat without opening a chat. Verify the second project's test result appears only on its own full-screen card, then return to PeekPal without losing its latest result.

## Boundaries

- [ ] Use authorized Codex session evidence. Preserve source access and distinguish proposed work from observed or reported results. Indicate stale or missing evidence. Never simulate activity to keep the screen moving.
- [ ] Preserve local-only reading, opt-in narration, usage limits and disconnect behavior. Do not expand what is sent to a model, introduce paid services or persist transcripts for this view.
- This is live coverage. Retrospectives, video export and a permanent project history are outside this story. Layout and typing speed remain open for comparison.

## Sample evidence

The 16 December 2026 session card review in `peeky-pal` compared the same seven generated stories before and after a layout change. At 1380 pt, six stories were shortened before the change and one afterward. At 820 pt, three were shortened before and none afterward. The separate live warning check used regenerated stories. Only the fixed samples support the numerical comparison.

Source in the original macOS repository — `.docs/done/2026/12/16/session-cards.md`.

## Scope of change

For the second monitor, this replaces the session-first presentation, carousel and headline-only animation described in the 15 December 2026 PeekyPal v1 requirements and plan. Existing session inspection remains available in the macOS app. On delivery, document live project reading, evidence and motion in this project's README and user guide.

The [monitor prototype](../../../../../design/PeekPal-Monitor.html) demonstrates the selected Midnight design with all four example streams visible. Its updates are scripted.
