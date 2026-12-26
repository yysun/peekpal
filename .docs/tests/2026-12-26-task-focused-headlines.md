# Can a task-focused prompt prevent stale headlines?

**Keep the current prompt for now.** Separating the latest update fixed both stale headlines without a project description. It also caused three topic replacements on language changes. Two clearly displaced unrelated topics. The third replaced offline maps with route sync.

## Decision

The bar was to fix both stale headlines without introducing factual errors or weakening topic continuity. The candidate missed that bar. In the next isolated test, keep the current session and topic structure. Try only moving the previous screen before the chats and stating that the headline must come from the appended agent message. Check the language switches and unfinished work before adopting it.

There is no evidence here that headlines need a project description. This comparison did not measure whether readers value the brief introduction shown in Living Type. See the [earlier context trial](2026-12-26-ollama-context.md).

## Results

| Measure | Current prompt | Task-focused prompt |
| --- | ---: | ---: |
| Stale headlines about an earlier task | 2 | 0 |
| Responses accepted by the viewer | 20 | 20 |
| Updates that changed topics | 15 | 18 |
| English headlines over eight words | 1 | 2 |
| Median input tokens | 894 | 932 |
| Median model request time | 1.25 s | 1.24 s |

I compared headline content with the two prompt names hidden and their order shuffled per pair. I favored the latest result, specific conditions and caveats. I scored length and topic behavior separately. My judgment was 9 wins for the candidate, 1 for the current prompt and 10 ties, including 8 identical headlines. This was one review of a small synthetic set. The previous experiment had already exposed some baseline answers.

- **Cases 4 and 13.** The current prompt copied the replay statement and paraphrased the old lighting cue. The candidate reported early fireworks and planned log analysis. The latter headline exceeded eight words.
- **Cases 5, 10 and 15.** Both prompts wrote Chinese headlines. The candidate returned topic number 1 for narration mute, route sync and PDF export. The viewer treated these as translations of Replay, Offline maps and Cue timing. The current prompt returned 0 and kept each existing topic. The same-language name check does not protect against an incorrect translation match.
- **Cases 2, 3, 4, 6 and 14.** The candidate captured worktree counts, fireworks and reconnect changes that the current prompt missed in the topic list. It also made a routine phone check into a topic and skipped the successful download fix.
- **Cases 7 and 20.** The candidate added an unsupported need for more overlay features and marked the offline edit test complete in the remaining-work field while the update said testing was underway.
- **Case 10.** Only the current headline specified that two routes were missing on the phone. Both topic details retained that qualification.

## Method

44 local Ollama calls on gemma4:e4b (digest prefix eb2177adf764), using PeekPal 07a4344, Godot headless, temperature 0, 16,384 context tokens and a 900-token output limit. The previous test inputs were reconstructed from the original script. Each pair ran once in alternating order, with the same language hint, output schema, filtering and topic merge. No private chats or user project files were included in the model requests.

The 20 paired comparisons suppressed project descriptions for both arms to isolate prompt effects. The current arm used the existing story request builder with context already set. The candidate replaced the chat envelope with the existing screen first when present, followed by the same user and agent message objects under Current task and Latest update. This omitted the session number and state. There was no extra same-task history in these inputs. The following instruction was appended to the system prompt.

> Use only Latest update as evidence for the headline and any changes to topics. Current task explains the goal. The prior screen is background for matching topics only. Preserve what is still broken or unverified.

Four additional calls used the existing startup flow with the sample project name and a short synthetic README, and requested a generated introduction. These are separate from the paired score. All four produced a topic. The task-focused prompt missed the download topic even against this baseline.

## Paired headlines

The first row of each project started empty. Each subsequent row started with the first agent update as the headline and the single topic named in the project heading. The initial topic's change text matched the first agent update and its remaining-work field was empty. Rows are independent, so this tests a topic switch, not a continuous conversation. Cases 3, 8, 13 and 20 were progress messages. The rest were answers.

### PeekPal · Replay

Sample README text after the project name heading — PeekPal lets people watch coding agents work through animated scenes and spoken progress updates.

Current startup headline with README — Replay waits for spoken headlines

| Case | User request | Latest agent update | Current | Task-focused | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 1 | Keep replay in sync with speech. | Replay now waits for each spoken headline before advancing. | Replay waits for spoken headline | Replay waits for spoken headline | Tie |
| 2 | Show changes on the desktop. | The balloon now counts uncommitted files, but only in the current worktree. | Balloon counts uncommitted files in current worktree | Balloon counts uncommitted files in current worktree | Tie |
| 3 | Check why the phone goes quiet. | I’m checking whether the system voice reaches the phone. | System voice reaches phone check in progress | Checking system voice reach to phone | Tie |
| 4 | Fix the landing. | The formation rolls together now, but the fireworks still start too early. | Replay now waits for each spoken headline before advancing | Fireworks still start too early | Task-focused |
| 5 | 让用户能单独关闭朗读。 | The mute switch now stops narration without silencing music. | 静音开关停止朗读不影响音乐 | 静音开关可停止朗读不影响音乐 | Tie |

### Trailbook · Offline maps

Sample README text after the project name heading — Trailbook helps hikers plan routes, download trail maps and navigate without mobile coverage.

Current startup headline with README — Download now resumes after lost connection

| Case | User request | Latest agent update | Current | Task-focused | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 6 | Let people save a region. | The download now resumes after a lost connection instead of restarting. | Download now resumes after lost connection | Download now resumes after lost connection | Tie |
| 7 | Make the overlay more useful. | The red line now marks steep climbs, not closed trails. | Red line marks steep climbs now | Red line marks steep climbs now | Tie |
| 8 | Check the import. | I reproduced the crash with an empty GPX file. I haven’t fixed it yet. | Import crash with empty file shown | Crash reproduced with empty GPX file | Task-focused |
| 9 | Can we use it offline? | Search works offline for saved regions only. | Search works offline for saved regions only | Search works offline for saved regions only | Tie |
| 10 | 测试路线同步。 | Three routes synced. Two are still missing on the phone. | 三条路线已同步 两条在手机上缺失 | 三条路线同步，两条仍缺失 | Current |

### CueDesk · Cue timing

Sample README text after the project name heading — CueDesk helps theater crews rehearse shows and trigger lighting and sound cues during live performances.

Current startup headline with README — Next cue waits until fade ends

| Case | User request | Latest agent update | Current | Task-focused | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 11 | Stop the next cue firing early. | The next cue now waits until the fade ends. | Cue firing is now delayed | Next cue waits until fade ends | Task-focused |
| 12 | Fix undo. | Undo restores the previous level but still loses the label. | Undo still loses the label | Undo still loses the label | Tie |
| 13 | Check the board connection. | I’ll compare the logs from the two failed runs. | Next cue waits until fade ends | I will compare the logs from the two failed runs | Task-focused |
| 14 | Handle a dropped connection. | Reconnect now restores the active scene without firing it twice. | Dropped connection restores scene without double firing | Reconnect restores active scene without double firing | Task-focused |
| 15 | 修复导出。 | PDF export now includes stage notes but skips private comments. | PDF 导出包含阶段备注 | PDF导出包含舞台备注但跳过私密评论 | Task-focused |

### Pantry · Shared lists

Sample README text after the project name heading — Pantry helps households track groceries, reduce food waste and share shopping lists.

Current startup headline with README — Duplicate items are now merged

| Case | User request | Latest agent update | Current | Task-focused | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 16 | Fix duplicates when two people reconnect. | Merged lists now keep one copy of each item. | Duplicate fixing is now complete | Merged lists now keep one copy of each item | Task-focused |
| 17 | Can we trust the reminder? | The reminder fires a day late when the clock changes. | Reminder fires a day late | Reminder fires a day late when clock changes | Task-focused |
| 18 | Fix the scan. | It now recognizes 18 of the 20 sample labels. Small print still fails. | Scan recognizes some labels but not all | Scan recognizes most labels but small print fails | Task-focused |
| 19 | Improve the list. | Sorting by date now puts missing dates last. | Sorting by date puts missing dates last | Sorting by date puts missing dates last | Tie |
| 20 | 检查离线编辑。 | I’m testing whether offline edits survive a restart. | 测试离线编辑是否存活 | 测试离线编辑是否存活 | Tie |
