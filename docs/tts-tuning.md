# Tune spoken headlines on your computer

If Qwen reads smoothly but starts late, try **Settings → Voice → Faster playback**. If you already hear gaps, leave it **Off**. The switch changes how much speech PeekPal waits for. It has no effect on speaking speed or how long Ollama takes to write a headline.

## Compare Off and On in five minutes

1. Choose **Qwen** under **Settings → Voice → Engine**. Turn on **Play on this Mac** or **Play on this PC** in a private place. This can make live project updates audible. Note your original settings so you can restore them.
2. Leave **Faster playback** off. Choose an English or Mandarin voice to hear a sample. Let it finish. Set the first sample aside because loading the model can take several seconds.
3. Try the same voice and text three times with the switch off, then three times with it on. To repeat a sample, choose another voice, let it finish and return to the one you're timing. Wait for each line to end before changing the setting. It applies to the next request.
4. Try a longer update in your usual workflow. Measure from **the headline appearing** to the first word you hear. Compare the middle of your three times for each setting. Note any pause inside a sentence or missing ending. Repeat in each language you use.
5. Repeat while your local model is writing an answer. Then start a local generation just after speech begins. A line can start quickly and still run out of audio when the GPU gets busy.

**Keep On only if you notice the shorter wait and speech stays smooth under your usual load.** If a pause appears only with On, switch it off and repeat that case. You can change it without restarting. Voice settings apply across projects on this computer.

## Find the delay

| What you notice | What to try |
|---|---|
| Only the first line is slow | Let Qwen warm up. Compare later lines before changing engines. |
| The text itself appears late | Check the headline model and any earlier updates still being read. The speech buffer only affects a line once PeekPal requests audio. |
| The first words are quick, then speech pauses | Turn Faster playback off. On a Mac, try minimizing PeekPal with ⌘M to reduce graphics work. If the GPU is still busy, try **Kokoro** on the CPU. |
| Both modes are slow | Check memory pressure in Activity Monitor on Mac or GPU and memory use in Task Manager on Windows. Compare with other generation work idle. Try **System** for local-only speech without loading Qwen. |
| Samples start sooner but phone playback is unchanged | Samples play locally. Relay keeps its usual buffer. On Mac a live line shared at the first audio batch keeps normal timing so the next headline won't cut it short. Use Qwen or Kokoro if you need shared speech. |

## What the switch can change

PeekPal automatically chooses when to start. There are no buffer or streaming interval fields to edit.

- **Apple silicon** can start with 1.2 seconds of audio. Three 400 ms batches must arrive within 1.08 seconds of the request. PeekPal must see the first two batches before the third, which must follow within 360 ms.
- **Windows** can start with 0.96 seconds of audio delivered within 864 ms, or 1.92 seconds within 1,728 ms.
- **Both** use normal buffering after a slow line until another complete line arrives with time to spare. A line that finishes synthesizing can play immediately.

On one 24 GiB M5 Mac with Qwen 0.6B, the average warm short headline started in 0.71 seconds with On and 1.13 seconds with Off. Seven of eight started within a second with On. These measurements end when the player receives its first audio frames. Your speakers, Bluetooth connection and other workloads can add delay. Shorter MLX intervals produced the first samples earlier but took longer to fill the 800 ms test buffer on average. The final Mac setting waits for 1.2 seconds of audio for more protection against stalls.

If you're comparing computers, record the chip, memory, Qwen model, language, line length, other GPU work, Off and On timings, and whether you heard a gap. Use a harmless sample and keep private chat text out of your report.
