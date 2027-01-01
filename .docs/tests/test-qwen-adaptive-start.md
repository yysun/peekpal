# Qwen adaptive start
0. Exercise the inclusive 864 ms boundary and 865 ms rejection, including 900 and 901 ms as slow arrivals. After a queue or reconnect, deliver SYNTHESIZING and the first PCM in one read on an old request. Confirm no early start when the rest of the first 960 ms arrives. A fresh replacement can qualify.
1. With headless Godot, dispatch Codex and Claude Code progress to the Windows Qwen player. Deliver 400 ms then 960 ms cumulative in 800 ms. Expect no start at 400 and local playback at 960. Repeat slowly, after cancellation, while held and on other engines and Mac. Expect the conservative gate for slow or ineligible streams and no stale playback.
2. With a listening Relay fixture, start a fast local line. Verify no early chunks, normal release at the original threshold and delivery through completion. Check muted playback and completed short lines.
3. On Windows with local Qwen 1.7B, warm once and stream eight English and Chinese samples into the updated player and the old timing rule side by side. Record first playback and generator skips before the tail. Run with Qwen 27B loaded and again generating synthetic updates. Expect faster average start on fast lines and no observed skips. Keep the live voice selection untouched. Use headless dummy audio, no physical speaker or phone claim.
4. Finish a slow line, then deliver a fast initial burst. Expect conservative buffering even after cancelling an intervening partial line. Complete a fast line and confirm recovery. In the GPU comparison, start Ollama immediately after playback starts on one more line after the busy run.
5. Under slowdown protection, deliver delayed status and PCM together, then finish within 90% of the audio duration only by the reset clock. The next fast burst must still wait. Only a line quick enough from submission can restore early starts.
6. Miss the first deadline and deliver 1920 ms at 1728 ms and 1729 ms on separate lines. Only the former can start early. Check suppression after a slow line at both thresholds and preserve Relay readiness until the original gate opens.
7. After the delayed request from step 4, let delivery recover on uncontended lines. Trigger a new local Ollama generation as soon as desktop playback starts ahead of the baseline. Record the actual buffered duration at that start, HTTP success and skips. The conservative run alone cannot cover this case.

8. Launch the packaged viewer headlessly with disposable settings and an available Qwen fixture. Check missing and malformed preferences, visibility, warning, On and Off, other engines, persistence after relaunch and reset. Local playback stays muted. Verify the option is hidden on non-Windows systems using a fixture or native run.
9. With both chat sources verify that Off waits at both fast boundaries. Change the option while a line is pending and verify only its replacement changes policy. Repeat the delayed-load comparison with the default player using identical PCM and compare start and skips with the original. In scenarios 0–7 early playback now requires opt-in. A sudden-load gap in the enabled mode is a disclosed risk, not a guarantee of uninterrupted playback.

10. In the packaged viewer toggle Faster playback On, Off and On again without switching engines. Submit a line through the host’s actual Qwen player after each click and check its timing policy before a worker can run. Confirm the pending line keeps its own policy and reset disables the next request.

## Observations on Windows
The deterministic player and Relay fixtures passed. Godot 4.8 used the dummy audio driver and the Qwen 1.7B CUDA worker. The control used the player from 59fc4d2 with the same PCM. Times measure request to first playback frame, excluding model loading and text generation. The live viewer retained its Wu-SFT selection.

| Workload | Lines | Control mean | Adaptive mean | Detector result |
|---|---:|---:|---:|---|
| Ollama loaded | 8 | 2458 ms | 2208 ms | No skips. One start at 960 ms of audio and one at 1920 ms |
| Concurrent Qwen 27B | 8 | 3958 ms | 3958 ms | No skips |
| Ollama launched at playback after slow lines | 1 | 2133 ms | 2133 ms | No skips |
| Ollama launched at early playback after recovery | 1 | 4567 ms | 800 ms | Adaptive player ran dry, control had zero skips |

All ten local text requests succeeded. Relay readiness matched control timing. Scenario 7 expected uninterrupted speech. The early player began with 960 ms in reserve and the generator reported 237 missed buffer fills before the tail. These are diagnostic counts, not a count of audible pauses.

## Default-off verification

The packaged viewer fixtures passed for invalid and absent preferences, both platform branches, switching engines, restart in another project, muted playback, live toggles and reset. Both chat sources exercised the enabled and disabled timing rules. The enabled path retains the earlier timing and its documented risk.

The final Windows GPU trial paired the default player with the original on five identical PCM streams. Both started at 1633, 3500, 6431, 3166 and 2300 ms respectively. Relay readiness matched. Three synthetic requests succeeded, one concurrent and two begun at playback. On the final sudden-load line both players reported 52 missed fills. Every other line had zero. This verifies timing parity, not immunity to stalls.

Mac exclusion superseded by qwen-mac-start. Windows behavior remains current.
