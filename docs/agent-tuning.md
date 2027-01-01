# Tune PeekPal’s local LLM and speech on the target computer

Give this file to a coding agent with access to the computer running PeekPal. Use the LLM section alone for late or inaccurate text, the TTS section alone for late or interrupted speech, or both when they compete for the GPU.

## Task to give the agent

> Benchmark PeekPal on this computer. Use installed local models and synthetic inputs. Compare my current setup with one alternative at a time. Preserve headline accuracy and uninterrupted speech first. Aim for warm short speech to start within one second of the voice request. Measure the delay from the agent update to playback separately. Keep the live viewer running, restore temporary changes and report the smallest change worth making. Recommend settings only unless I explicitly ask you to apply them.

## 1. Establish the baseline

Read the instructions for the checkout and record the exact PeekPal version or commit. Check which controls exist in **this build**. If you only have a packaged viewer, use the available controls and mark internal timings unavailable. Never substitute a different build’s benchmark numbers.

- Set a trial budget before loading models. Default to 20 minutes, no downloads and no paid calls. Test the current setup and at most two installed alternatives. If time runs out, return the verified comparisons and name the missing cases.
- Record OS, chip, GPU, physical RAM, dedicated VRAM if present, power mode, viewer state, audio device, voice engine and speaker, Faster playback, language, Echo, headline source, server, model, quantization, active context and loaded models. Keep secrets and chat content out of logs.
- Use a disposable project, private test home and synthetic fixtures. Keep account, workspace and privacy checks intact. Do not send chat excerpts to an unverified service. Leave the live viewer, sharing, paired devices, installed weights and private settings files alone. A viewer running under `dev:godot` restarts on source edits. Use a separate copy for instrumentation.
- Use an isolated worker or server for settings experiments. Only unload or reconfigure a shared model with authorization and a way to restore it. Skip a condition if another client needs the model. Record the reason.
- Track the processes and files you create. On success, error or timeout, stop only your own workers, remove temporary data and verify the original viewer and model residency. If asked to apply settings, keep only the selected changes and document how to reverse them.

### Read-only inventory

For default local Ollama, query the loopback service directly. Use `curl.exe` in Windows PowerShell. Skip these probes for other providers. Keep model IDs, sizes, digests, context and device placement where available. Do not include credentials or unrelated model metadata in the report.

```sh
curl --noproxy '*' -fsS --max-time 5 http://127.0.0.1:11434/api/tags
curl --noproxy '*' -fsS --max-time 5 http://127.0.0.1:11434/api/ps
```

On Apple silicon, inspect the local counters before starting the timed run.

```sh
sysctl -n machdep.cpu.brand_string hw.memsize
ioreg -r -c IOAccelerator -l | grep 'PerformanceStatistics'
sysctl kern.memorystatus_vm_pressure_level vm.swapusage
```

On Windows with an NVIDIA driver, use the GPU monitor if present.

```powershell
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    nvidia-smi --query-gpu=name,utilization.gpu,memory.used,memory.total --format=csv
}
```

Sample available device counters in the background during synthesis and generation. Start around 200 ms between samples and record actual timestamps. If polling changes latency, reduce the rate. Report mean and peak GPU use, peak memory, pressure transitions and swap change over the measured window. Keep idle samples separate. On Mac, use Device Utilization % if present and report unified memory pressure. Avoid adding GPU allocations to total RAM use on a shared-memory machine. If counters are missing, report unknown. A model resident on the GPU can still be idle.

## 2. Locate the delay

Use a monotonic clock and a per-trial ID. Capture these events in the same process where possible. Never subtract timestamps from clocks with unrelated origins.

| Event | Observation |
|---|---|
| A | Eligible agent update enters PeekPal |
| B | Headline request starts |
| C | PeekPal accepts a valid response |
| D | Headline appears |
| E | Voice request submitted, before loading or queueing |
| F | First nonempty PCM reaches the player |
| G | First samples handed to the playback generator |
| H | Last PCM received and synthesis completed |

Report **B − A** for queueing, **C − B** for model service including checks, **D − C** for display wait, **F − E** for first audio, **G − F** for buffering, **G − E** for voice delay and **G − A** for end-to-end delay. For direct agent text, omit B and C. Include failed requests in the failure count. A stale headline is never a zero-latency success.

Measure speech production as audio seconds divided by elapsed seconds from E to H. At 24 kHz mono signed 16-bit PCM, 48,000 bytes equal one second. A speed below 1× means sustained playback consumes audio faster than the worker supplies it. A fast average can still hide a stall. Track both of these checks.

- Count generator missed fills before the final audio is handed off. Exclude the normal empty tail. One audible pause can involve many missed fills.
- Immediately before each new batch after playback starts, calculate **lead in ms = previously received audio duration in ms − elapsed ms since G**. Use uninterrupted trials for this calculation. Flag negative lead even when the generator reports zero skips.

A headless generator measures the handoff to playback. Only claim audible delay or sound quality when you can measure the output path or have a listener’s assessment. With UI access alone, time visible text to audible speech and label it a separate measurement.

### Pick the next experiment

| Observation | Change first | Recheck |
|---|---|---|
| C − B dominates even with speech off | Try a smaller local chat model at the same context. | Correct results per attempt and the slowest warm request. |
| D − C grows during a burst | Repeat with speech off, then Echo off. | Queue drain time. Display and earlier speech can hold a ready headline. |
| F − E is long only after idle | Repeat immediately with both models resident. | Cold load time, memory pressure and eviction. |
| G − F dominates and audio lead stays positive | Compare Qwen Faster playback Off and On. | Long lines under sudden load and short starts under one second. |
| GPU use rises and audio lead approaches zero | Restore normal buffering, then compare CPU speech or a smaller LLM, one change at a time. | Missed fills, minimum lead and last headline delay. |

## 3. Tune the headline LLM

**Choose a model that preserves the decision a reader needs to make.** Start with **Agent messages** as the direct-text baseline. Then compare the current local chat model with one smaller installed model. If it loses material facts, try a more capable candidate that fits alongside the voice engine. Exclude embedding-only and remote models.

| Parameter | Experiment | Keep the change when |
|---|---|---|
| Model size | Compare actual installed model IDs. Record parameter count, active parameters if known, quantization, file size and resident bytes separately. | The smaller model keeps facts and language intact and reduces delays or pressure. |
| Quantization | Compare two installed variants of the same model at the same context. If family or size also changes, describe a whole-model comparison. | Memory falls without new errors, omissions or longer waits. |
| Context length | Start with the active server value. For suspected truncation, compare the next supported size, for example 4K → 8K → 16K. For memory pressure, test one smaller size that still fits the workload. Verify the effective context after loading. | Long inputs keep the required facts and the combined workload remains stable. |
| GPU placement | Where the local server supports it, compare automatic placement with a supported lower offload setting in an isolated instance. Verify actual residency. | Voice gaps or memory pressure improve without making the headline queue grow. |
| Echo and residency | Compare Echo off and on separately. Separate first use after idle from warm service. At the default Ollama address PeekPal requests a ten-minute keep-alive. | The user benefits from the acknowledgment or warm start enough to justify the extra request or resident memory. |

Do not tune for a target GPU percentage. A busy GPU with a shrinking queue and healthy audio lead can be fine. If the GPU stays busy **and** speech lead falls, compare a smaller LLM or CPU speech. If the GPU is quiet but headlines are late, inspect queue time, loading, CPU fallback, model validation and display holds first.

### Run a comparable workload

1. Disable speech and Echo in the isolated fixture. Hold the language, prompt, schema, inputs and model residency constant. Test one variable per pass. Record loading separately, warm once, then alternate baseline and candidate order.
2. Feed both models the same synthetic updates. Include a future plan, a partial failure, a condition, a completed result and an unresolved question. Include both languages if used. For example, “Twelve passed, two failed. Do not deploy.” must retain the blocker. “修复已完成，Windows 尚未验证。” must retain the unverified platform.
3. Compare accepted, accurate headlines per attempt. Reject a candidate that invents completion, drops a blocker, changes a count or implies permission. Record schema failures, timeouts and unavailable headlines separately. Count tokens per second only if the backend reports token counts and decode duration. PeekPal’s displayed agent token count belongs to the source chat.
4. Test a burst of three updates and measure the wait for the last one. With voice restored, check whether the queue drains. Keep Live and Replay results separate. Replay takes one filtered update of up to 300 characters and reuses summaries within the replay. Return to Live before repeating. Test Live with fresh synthetic updates for context, topics and queue behavior.

For source-level trials, use the request and acceptance paths in `app/common/story.gd` and `app/common/story_server.gd`. Use `tests/fixtures/stories.json` and `tests/story.test.mjs` for the expected request structure. Verify the build’s actual fields. The reference build uses non-streaming JSON schema output, temperature zero and a 900-token summary ceiling. Echo has a separate 96-token ceiling. The server controls context size. Changing prompt, sampling, token ceilings or request protocol is a development experiment outside normal Settings. A free-form generation speed test alone cannot select a headline model.

For instrumentation, time `generate_one()` through the accepted update in `story_server.gd`. Capture the earlier enqueue time separately. At the player use `submitted_at`, the first nonempty `line_sound`, the first increase in `played`, and `line_ended`. Ignore failed or cancelled completions when computing speed, but include them in the failure report. `requested_at` can reset on a worker status message and would hide some queue time.

## 4. Tune TTS and playback

**Hold the text and voice constant.** Test the current engine first. Use System as a local latency reference or Kokoro as a CPU alternative when shared speech is required. Compare Qwen sizes only if both are installed and supported by the active backend. The documented Mac MLX setup uses 0.6B 8-bit. Windows can use 1.7B CUDA or 0.6B depending on installation and fallback. Verify which backend actually ran. The installation determines the model size.

Use these four synthetic inputs, or a fixed equivalent set for the user’s languages.

| Input | Text |
|---|---|
| English short | All tests passed. |
| Mandarin short | 测试全部通过。 |
| English long | The latest update fixes the login problem and keeps the settings in place when you restart the application. |
| Mandarin long | 最新的更新修复了登录问题，重新启动应用之后，之前保存的设置也会保留。 |

Measure a cold start separately if feasible. Warm the worker, then compare **Faster playback Off** and **On** where available. For a buffer-only comparison, deliver identical PCM and arrival timestamps to both players. For different models or streaming intervals, hold inputs and seeds fixed and compare duration, missing or repeated samples and continuity. Different synthesis runs may produce different audio.

| LLM condition | How to prove it |
|---|---|
| Unloaded | Verify the test model is absent from residency before and after the line. |
| Resident and idle | Verify residency and no benchmark generation. Disclose any other activity you cannot rule out. |
| Already generating | Wait for the first generated token, start TTS and verify generation overlaps synthesis. |
| Starts during speech | Trigger local generation at G. Record dispatch lag, first token and last token. Repeat after an actual early start if playback fell back. |

Use synthetic local generation to create contention. A request that completes before speech starts or starts after synthesis ends cannot establish contention. For a paired trace use the same trigger for both players, then confirm the selected policy with a fresh run triggered at its own G.

### For agents authorized to change playback code

Under `app/common/`, read `served_voice.gd`, `streamed_sound.gd`, `speech.gd` and `sites_voice.gd`. Check `app/scripts/voice_server.py` on Mac and `app/scripts/qwen_windows.py` on Windows. These are code parameters. Check the running version before using these reference values.

| Parameter | Reference and experiment |
|---|---|
| Mac streaming interval | Start at 400 ms. In an isolated MLX worker compare 320 and 160 ms. Record actual PCM batch lengths, time to playable reserve, production speed and waveform continuity. |
| Mac reserve | Compare conservative buffering and 800, 1200 and 1600 ms on identical audio. The opt-in policy requires a distinct 800 ms observation, 1200 ms by 1080 ms from submission and a third batch within 360 ms of the pair. |
| Windows reserve | Check 960 ms by 864 ms and 1920 ms by 1728 ms. Preserve the Windows deadlines when tuning Mac. |
| Slowdown recovery | Delay a complete line beyond 90% of its audio duration. A cancelled line must not clear suppression. Verify a complete fast line restores eligibility on the next request. |

Replay this failure before recommending a smaller reserve. Cumulative audio of **400, 800, 1200 and 1600 ms** arrived at **183, 358, 749 and 2181 ms**. Starting at 800 ms produced 71 missed fills. Even starting at 1200 ms would leave **749 + 1200 − 2181 = −232 ms** of lead. The third batch took 391 ms, so the Mac guard correctly waited.

Verify Off against the original player. Check cancel and replace, pause and resume, engine switches, delayed status, both reader fixtures, muted desktop, two queued lines with a delayed phone and Relay readiness. Never trade away remote timing for a local gain. Use the repository’s selected tests and a separate real-model run. Stand-in workers can verify control flow only.

## 5. Decide and report

Screen each candidate once. Repeat the promising comparisons at least three times per case within budget. Report sample counts, median and worst warm delay, plus the number of short starts below one second. For small samples show individual outliers. Separate cold loads and avoid pooling different machines or output paths.

1. Reject new factual errors, lost speech, negative lead, extra missed fills or remote regressions. If the baseline already fails, report the unresolved failure instead of declaring a winner.
2. Among candidates that pass, prefer one that improves the actual bottleneck in repeated paired runs. If the gain is smaller than run-to-run variation, keep the original setting.
3. Confirm the LLM and voice together under normal load and sudden contention. If either cannot be tested, call the recommendation provisional. Do not present an isolated component result as end-to-end performance.

Return the exact baseline and proposed settings, the parameter changed, measurements, rejected alternatives, remaining limits and restoration status. Use one row per configuration and workload. Use `unknown` for missing observations and `n/a` for stages that do not apply.

| Build, LLM, context, voice, mode | Workload / n | Correct / attempts | Headline ms | First PCM ms | Voice start ms | End-to-end ms | Speed × | Min lead ms / skips | GPU mean / peak | Memory / pressure |
|---|---|---|---|---|---|---|---|---|---|---|
| Baseline | | | | | | | | | | |
| Candidate | | | | | | | | | | |

End with a concrete action such as “Keep the current LLM, switch Qwen Faster playback off, and retest the long Mandarin line while generating.” State what was actually applied and what remains a recommendation.
