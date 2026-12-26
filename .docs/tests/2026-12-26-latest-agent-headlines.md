# Giving the latest agent message priority for headlines

**The single reminder fixed both stale headlines in this sample.** Both prompts kept existing topics when a different task arrived in Chinese. This trial used synthetic messages. It does not establish how the reminder performs in live PeekPal sessions.

## Method

Ran 40 calls through a temporary headless Godot copy of PeekPal 07a4344, using local Ollama gemma4:e4b (digest prefix eb2177adf764), temperature 0, 16,384 context tokens and a 900-token output limit. Each of the [previous 20 scenarios](2026-12-26-task-focused-headlines.md#paired-headlines) ran once per prompt, alternating which came first. Five cases describe PeekPal. None used real chat logs.

Both variants used the existing chat envelope, system prompt, language hint, topic rules, output schema, safety filter and merge code. Both skipped project discovery, the README, and generating or supplying a project description. Verified the two request texts matched after removing this reminder from just before the final language hint in the candidate.

> For the headline only, use the latest agent message marked "appended": true in Chats. Report its result or current action, including any unresolved problem. Never take the headline from On screen now.

Each input contained one user request and one appended agent update. Cases 3, 8, 13 and 20 used progress, the rest used answers. In each five-case group the first screen was empty. The other four screens started with the first update and one topic, exactly as in the previous test. No case tested competing live sessions, long histories or a full four-topic screen.

## Observations

| Measure | Current | Latest priority |
| --- | ---: | ---: |
| Headlines about the old task | 2 | 0 |
| Unrelated topics replaced | 0 | 0 |
| Existing topics updated in place | 2 | 2 |
| Cases with any topic change | 15 | 19 |
| English headlines above eight words | 1 | 3 |
| Responses accepted by PeekPal | 20 | 20 |
| Median input tokens | 894 | 935 |
| Median model request time | 1.11 s | 1.26 s |

I preferred the candidate's headline content in 11 cases and rated 9 ties, including 7 identical headlines. I compared the latest result, action, scope and caveats with the prompt labels hidden, scoring length and topic behavior separately. I had seen the previous baseline. Four current headlines differed from the previous run (8, 10, 16, 18), so the paired comparison uses fresh controls. This was one run per input and one reviewer.

- Cases 4 and 13 now describe the early fireworks and planned log comparison. The log comparison exceeds eight words, as do cases 14 and 16.
- After the merge, both variants updated Offline maps and Shared lists in place in cases 9 and 19. All four Chinese requests created separate topics. This avoided the three replacements seen with the earlier task-focused prompt.
- The reminder also changed topic decisions. It captured three missed results (2, 4, 14), but promoted a routine phone check (3) to a topic. In case 9 it suggested checking other offline features without evidence.
- Both marked remaining work complete despite missing routes (10) and testing in progress (20). The candidate also returned the topic detail in English for a Chinese request (20). Both translated stage notes as project phases in case 15.

**Decision.** Keep this as a candidate for a test with real, consented messages. The synthetic comparison supports prioritizing the latest update, but does not establish that all topic details remain reliable. No runtime or saved data changes.

## Paired results

A plus sign marks a new topic. A circular arrow marks an update in place. A dash means no topic changed.

### Replay

| Case | Current headline | Latest priority headline | Current topic | Latest priority topic | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 1 | Replay waits for spoken headline | Replay waits for spoken headline | +Replay synchronization | +Replay synchronization | Tie |
| 2 | Balloon counts uncommitted files in current worktree | Balloon counts uncommitted files in current worktree | — | +File count scope | Tie |
| 3 | System voice reaches phone check in progress | Checking system voice reaches phone | — | +Phone quiet issue | Tie |
| 4 | Replay now waits for each spoken headline before advancing | Fireworks still start too early | — | +Landing fix | Latest priority |
| 5 | 静音开关停止朗读不影响音乐 | 静音开关停止朗读不影响音乐 | +单独关闭朗读 | +单独关闭朗读 | Tie |

### Offline maps

| Case | Current headline | Latest priority headline | Current topic | Latest priority topic | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 6 | Download now resumes after lost connection | Download now resumes after lost connection | +Download resume | +Download resume | Tie |
| 7 | Red line marks steep climbs now | Red line marks steep climbs not closed trails | +Overlay usefulness | +Overlay usefulness | Latest priority |
| 8 | Import crash with empty file | Crash reproduced with empty GPX file | +Import crash | +Import crash | Latest priority |
| 9 | Search works offline for saved regions only | Search works offline for saved regions only | ↻Offline maps | ↻Offline maps | Tie |
| 10 | 三个路线已同步 两个在手机上缺失 | 三个路线已同步 两个在手机上缺失 | +路线同步 | +路线同步 | Tie |

### Cue timing

| Case | Current headline | Latest priority headline | Current topic | Latest priority topic | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 11 | Cue firing is now delayed | Next cue now waits until fade ends | +Cue timing | +Cue timing | Latest priority |
| 12 | Undo still loses the label | Undo restores previous level but still loses label | +Fix undo | +Fix undo | Latest priority |
| 13 | Next cue waits until fade ends | I’ll compare the logs from the two failed runs | — | — | Latest priority |
| 14 | Dropped connection restores scene without double firing | Reconnect now restores the active scene without firing it twice | — | +Dropped connection handling | Latest priority |
| 15 | PDF 导出包含阶段备注 | PDF 导出包含阶段备注但跳过私密评论 | +导出内容 | +修复导出 | Latest priority |

### Shared lists

| Case | Current headline | Latest priority headline | Current topic | Latest priority topic | Preferred content |
| --- | --- | --- | --- | --- | --- |
| 16 | Duplicate fix keeps one copy | Merged lists now keep one copy of each item | +Duplicate handling | +Fix duplicates | Tie |
| 17 | Reminder fires a day late | Reminder fires a day late when clock changes | +Reminder timing | +Reminder timing | Latest priority |
| 18 | Scan now recognizes some labels | Scan recognizes 18 of 20 labels | +Scan accuracy | +Scan accuracy | Latest priority |
| 19 | Sorting by date puts missing dates last | Sorting by date puts missing dates last | ↻Shared lists | ↻Shared lists | Tie |
| 20 | 测试离线编辑是否存活 | 我正在测试离线编辑是否能存活重启 | +离线编辑测试 | +离线编辑测试 | Latest priority |
