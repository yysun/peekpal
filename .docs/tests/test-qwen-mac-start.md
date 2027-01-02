# Qwen Mac start scenarios

1. Capture viewer PID and Ollama model/context. Warm the installed Qwen voice server in isolation. For short and long synthetic updates in both English and Mandarin, fan out identical timed PCM to Godot headless players for the current Mac policy and fixed 800/1200/1600 ms gates (allow completion). Count generator skips before the tail, not silence at normal drain. Record request to first PCM and generator start, reserve, duration and completion pace. Sample device utilization and system pressure.
2. Repeat with Ollama unloaded, loaded idle, already emitting tokens and triggered immediately at first playback. Check residency, streaming overlap and completion. Check sudden contention after an actual early start on a recovered player. Keep the live viewer. Replay contaminated runs. Compare shorter MLX intervals with 400 ms on matched text, pace, start and gaps, checking PCM continuity.
3. In isolated settings check missing and invalid values, warning, opt-in, restart, reset, other engines and pending line. Exercise both sources through playback. Verify exact acceptance and rejection timing, slow-line suppression and recovery, hold, cancel/replacement, delayed status and retries. Check that Relay waits for normal readiness even during early playback and sends completed lines. Cover disabled local speech and phone reception with existing fixtures.
4. Compare the final enabled and disabled player against original timing on the same real streams across workloads. Check earlier warm playback where possible, no extra underruns, default and Relay parity. Report headless limits. Verify original viewer and Ollama residency, remove temporary processes and files.
5. In a muted Mac host fixture, queue two Qwen lines with a matching direct listener. Delay simulated phone consumption past the fast player's drain plus normal gap, but within the original budget. Compare Off and On. The next line must not stop the first earlier. Check a listener present by first PCM, an audible Mac, and a subsequent local-only line. Use existing phone fixtures for actual socket reception.
6. Replay the actual stall (400/800/1200/1600 ms at 183/358/749/2181 ms) through the Mac player. Expect conservative timing. Exercise the inclusive 360 ms recent gap and 1080 ms total deadline and rejection one ms later, including a coalesced first read without a separate pair. In the final trial compare the wall-clock reserve before every subsequent batch with the control as well as measuring generator skips.

## Trial method

Apple M5, 24 GiB unified memory, Godot 4.8 stable, mlx-audio 0.6.13, MLX 0.33.0 and the installed 8-bit Qwen3-TTS 0.6B CustomVoice. Ollama ran nemotron-3.5-bolt:e4b-nvfp4 (4,096 tokens of context, 7.27 GB resident). The original checkout continued to run the development watcher and viewer.

Use the installed Python environment and an isolated copy of the player. Run voice_server.py's SocketHub with Qwen on a private socket. After the worker's built-in warm-up, exercise one extra Mandarin line before each series. Seed MLX, NumPy and Python per input. Use default Ryan and Vivian and the same seeds in each condition.

| Input | Seed | Text |
|---|---|---|
| EN short | 17 | All tests passed. |
| ZH short | 18 | 测试全部通过。 |
| EN long | 19 | The latest update fixes the login problem and keeps the settings in place when you restart the application. |
| ZH long | 20 | 最新的更新修复了登录问题，重新启动应用之后，之前保存的设置也会保留。 |

Send one request per input. Give every player the same socket bytes on each 120 Hz headless tick via unpack(). Record elapsed wall time from submission to first 24 kHz PCM, first generator push and completion. Use the player at 294ced9 as control. For the fixed comparisons call play_on() at the specified reserve or completion, then use normal refill behavior. Count get_skips() before the last audio is handed off. A skip is a missed fill. The dummy driver measures neither Core Audio output latency nor how many pauses a listener hears.

Check /api/ps around each request. For concurrent work stream a synthetic numbered calendar testing task from /api/generate, temperature zero, 540 tokens maximum. Start speech on first token. For sudden load submit the same request on the first generator push of the 800 ms player in the comparison and the enabled player in final verification. Check the final token and HTTP completion. Use ioreg IOAccelerator Device Utilization % and sysctl kern.memorystatus_vm_pressure_level samples roughly every 120 ms through synthesis. Both are system-wide. Other activity includes the live viewer. Report pooled audio seconds per synthesis second including startup, sample-weighted GPU utilization and observed pressure levels. Values are descriptive, with one rendition per input per condition in each pass.

## Paired comparison before the change

Means in ms over the four inputs per row. All four playback policies had **zero missed fills** in all 16 runs. The hashes and durations matched across workloads for each input (4.00, 2.40, 7.04 and 8.48 s in table order).

| Ollama | First PCM | Current | 800 | 1200 | 1600 | Speed | GPU mean / peak | Pressure |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Unloaded | 182 | 776 | 322 | 478 | 628 | 2.56× | 85 / 94% | Normal |
| Idle | 259 | 863 | 415 | 563 | 713 | 2.50× | 83 / 92% | Normal, warning |
| Generating | 300 | 1264 | 564 | 789 | 1032 | 1.65× | 99 / 100% | Normal |
| At playback | 241 | 1106 | 399 | 622 | 862 | 1.65× | 95 / 100% | Normal |

The shortest observed lead with an 800 ms start was 549 ms (previous cumulative PCM duration minus time since start just before the next batch). The four sudden requests went out within 1 ms of the start event and emitted their first tokens 111–156 ms after playback began. All eight competing generations produced 540 tokens and lasted through synthesis. One separate initial probe after server startup saw a 1434 ms wait for PCM under memory pressure and a 2683 ms control start. Excluded from warm means. No reserve fixes that first wait.

## MLX interval trial

Only the temporary worker varied streaming_interval. Each row covers the four seeded inputs, using 5, 4 or 2 codec frames per batch at 12.5 Hz. Times in ms. The 320 ms batches crossed the 800 ms target at 960 ms of PCM.

| Ollama | Interval | First PCM | 800 ms gate | Current policy | Speed |
|---|---:|---:|---:|---:|---:|
| Idle | 400 | 193 | 334 | 776 | 2.61× |
| Idle | 320 | 164 | 404 | 880 | 2.58× |
| Idle | 160 | 106 | 374 | 898 | 2.36× |
| Generating | 400 | 306 | 550 | 1248 | 1.60× |
| Generating | 320 | 256 | 662 | 1470 | 1.54× |
| Generating | 160 | 183 | 609 | 1697 | 1.46× |

All 24 runs had zero missed fills. Matched waveforms had the same sample counts and 62.8–74.4 dB signal-to-difference ratio against 400 ms using summed squared samples. This checks large discontinuities but cannot establish perceived quality. The 400 ms reference ran first for each input, alternating the order of the two candidates. Headless fixtures also ran during part of the concurrent series. Only the dedicated comparison and final pass are used for the playback decision. Keep 400 ms for both modes.

## Player and sharing checks

At 3501fe0 both reader fixtures exercised the last missing sample, the inclusive 720 ms deadline and 721 ms rejection, Windows 864/865 and 1728/1729 ms boundaries, an old submission with coalesced status, slow history, cancellation, recovery, hold and relay readiness. Settings tests checked default, malformed preference, On/Off while pending, engine selection, restart and reset. A simulated muted Mac with a matching direct listener and a second line queued started at 800 ms without the listener guard. With the guard, both modes waited for the remaining audio and kept the first line for the simulated three-second phone budget. An audible Mac also waited for a listener joining during synthesis and a subsequent unshared line could start early. Phone and Relay integration ran over local fixtures.

The first npm test run reported two mock server launches instead of one in the project-switch fixture (22.6 s). It passed alone (2.4 s) and on an unchanged npm test rerun (89 passed, 6 Windows-only skips, 0 failed). The cause of the transient failure was not established. No physical iPhone, speakers or native Windows trial.

## Rejected 800 ms candidate

On the next pass, the long English line with Ollama unloaded reached 800 ms by 358 ms. The third batch took 391 ms and the fourth another 1432 ms. The 800 ms player missed 71 fills, while the original missed none. At a fixed 1200 ms start, the clock would still have run 232 ms past available audio, despite no dummy-driver skips. Cause of the system stall unknown. This supersedes the 800 ms conclusion. Requiring the third batch to take at most 360 ms caught the slowdown before playback in the regression fixture.

## Final verification at 6165fdb

The unmodified player from 294ced9, the disabled and enabled players and all three fixed gates received identical PCM on each tick. Off and the original started on the same tick in all 16 cases. Relay readiness or completion matched on all three paths. Zero missed fills. The lowest estimated reserve before the next batch was 906 ms for enabled playback. All times in ms. Pressure 1 is normal and 2 is warning. Idle means the model was resident without a benchmark generation request. Other applications and the live viewer were not suspended.

| Ollama | Input | First PCM | Original / Off | On | Synthesis | Audio | GPU % | Pressure |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| unloaded | ES | 195 | 787 | 478 | 1570 | 4000 | 81.8 | 1 |
| unloaded | ZS | 176 | 734 | 459 | 909 | 2400 | 70.8 | 1 |
| unloaded | EL | 177 | 742 | 461 | 2569 | 7040 | 84.3 | 1 |
| unloaded | ZL | 177 | 741 | 460 | 3076 | 8480 | 82.7 | 1 |
| idle | ES | 403 | 1329 | 853 | 2360 | 4000 | 79 | 2 |
| idle | ZS | 593 | 1462 | 1028 | 1686 | 2400 | 99.2 | 2 |
| idle | EL | 178 | 753 | 469 | 3103 | 7040 | 87.4 | 1 |
| idle | ZL | 177 | 736 | 452 | 3119 | 8480 | 78.7 | 1 |
| active | ES | 428 | 1291 | 844 | 2452 | 4000 | 93.2 | 1 |
| active | ZS | 338 | 1217 | 803 | 1470 | 2400 | 94.2 | 1 |
| active | EL | 361 | 1252 | 787 | 4119 | 7040 | 99.1 | 1 |
| active | ZL | 445 | 2852 | 2852 | 6161 | 8480 | 96.4 | 1 |
| late | ES | 267 | 1349 | 724 | 2676 | 4000 | 98.7 | 1 |
| late | ZS | 178 | 903 | 468 | 1138 | 2400 | 86.7 | 1 |
| late | EL | 194 | 885 | 486 | 3608 | 7040 | 94.7 | 1 |
| late | ZL | 178 | 895 | 460 | 4412 | 8480 | 97.1 | 1 |

| Ollama | Original / Off | On | Speed | GPU mean / peak |
|---|---:|---:|---:|---:|
| Unloaded | 751 | 464 | 2.70× | 82 / 91% |
| Idle | 1070 | 700 | 2.13× | 85 / 100% |
| Generating | 1653 | 1322 | 1.54× | 96 / 100% |
| At playback | 1008 | 534 | 1.85× | 96 / 100% |

Mean start over 16 lines improved from 1120 to 755 ms. Short lines went from 1134 to 707 ms and long lines from 1107 to 803 ms. Seven of eight warm short starts were below a second. The idle Mandarin line started at 1028 ms under a memory warning. The long Mandarin line under generation received its third batch at 1144 ms, missed the deadline and correctly retained the 2852 ms control start. The other 15 starts had 1200 ms buffered.

Before the sudden-load group, inject a four-second worker delay. The resulting 2240 ms line took 5435 ms. Slow history remained set during the next line (1854 ms for 2400 ms of speech) and cleared on completion. All four subsequent early starts triggered Ollama within 0–7 ms. First tokens followed 87–237 ms after playback began. All eight active and sudden generations emitted 540 tokens and lasted past synthesis.

The revised Godot fixture passed the recorded stall, coalesced read, exact 1080/360 ms deadlines and one-ms misses. The updated phone queue fixture passed using three batches. npm test again encountered the same mock launch failure (23.0 s). The focused case passed (2.6 s), followed by an unchanged npm test pass (89 passed, 6 skipped). The model and context were restored, verified with /api/ps. The benchmark worker and players exited. The original dev watcher kept running. Its Godot child changed during independent iPhone edits in the watched checkout. The benchmark branch was isolated from those changes.
