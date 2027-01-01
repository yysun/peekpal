# Tune text-to-speech in PeekPal

**Start with the symptom.** If the words appear promptly but you wait for the voice, try Qwen’s **Faster playback**. If the voice pauses in the middle of a sentence, leave it **Off** while you test. If the text itself is late, [tune the headline model](llm-tuning.md) first.

For a measured comparison on your hardware, give your coding agent the [LLM and speech tuning procedure](agent-tuning.md).

## Choose an engine

Open **Settings → Voice**, turn on **Play on this Mac** or **Play on this PC**, and choose **Engine**. Pick a voice under **English** or **Mandarin** to hear a sample. If **Faster playback** is missing, check that Qwen is the selected engine and your build includes the option for your platform.

| What matters most | Try first | What to check |
|---|---|---|
| Quick local speech with no model setup | **System** | You need an installed voice for each language. System speech stays on the computer. |
| Keeping the GPU available for a local language model | **Kokoro** | It runs on the CPU and can also read live updates to a phone or browser. |
| Qwen voices in both languages | **Qwen** | Test while your local model is busy. The two models can compete for GPU time and memory. |
| Spoken Shanghai dialect | **CosyVoice Wu** | Choosing Shanghainese also asks the headline model for Shanghai dialect. |

Use a private place and a project with harmless updates. Turning playback on can make live project details audible. Note your original settings first. Voice preferences apply across projects on this computer.

## Compare Qwen with Faster playback off and on

1. **Use the same text.** Once your live updates have finished, set **Settings → Headlines → Headline source** to **Agent messages**. In Plane, press **1** for the last hour or **2** for the last day. Find a short update and a longer sentence. Use the same lines, language, voice and audio device for both runs. Replay reads the original filtered text locally.
2. **Warm the voice.** Select Qwen and let a sample finish. Record the first wait separately if startup matters to you. Loading can dominate the first line.
3. **Time Off.** Leave **Settings → Voice → Faster playback** off. Play through the two lines three times. Start timing when each line appears and stop at its first audible word. Listen to the end for gaps or clipped words. Let the line finish before seeking or changing settings. **Space** pauses both replay and speech.
4. **Time On.** Press **Escape** to return to Live, turn on **Faster playback** and replay the same lines. It applies to the next request. For each line, sort the three times and compare the middle values. Repeat in the other language if you use both.
5. **Test a sudden load.** Repeat the long line while your local model is generating. Then start generation just after the first word. Listen for a pause partway through. On a Mac, you can also compare with PeekPal minimized using **⌘M** to reduce graphics work.

| Line and workload | Off, middle time | On, middle time | Pauses or lost words |
|---|---|---|---|
| Short, quiet computer | | | |
| Long, model already busy | | | |
| Long, generation starts mid-line | | | |

**Keep On only if the shorter wait is noticeable and speech stays smooth under your usual load.** If either mode stutters, try Kokoro with the same busy workload. If every engine starts late, compare built-in speakers with your usual output device.

Press **Escape** or **Live** to finish. Restore your headline source and preferred voice. Check a live update with your usual listeners connected. A sample alone cannot predict phone playback. Relay keeps its usual buffer. On Mac, a matching live listener at the first audio batch also keeps the desktop on its usual schedule so the next headline doesn’t interrupt the phone.

## How much does Faster playback change?

The switch is off by default. It changes when playback starts. Speaking rate stays the same. PeekPal manages the buffer automatically.

| Platform | When an early start is possible |
|---|---|
| Apple silicon | Three 400 ms batches supply 1.2 seconds of audio within 1.08 seconds of the request. PeekPal must observe the first pair separately and receive the third batch within another 360 ms. |
| Windows | 0.96 seconds of audio arrives within 864 ms, or 1.92 seconds within 1,728 ms. |

After a slow line, PeekPal uses normal buffering until a whole line arrives with time to spare. Completed lines can play immediately. A sudden slowdown after playback starts can still cause a gap.

On a 24 GiB M5 Mac with Qwen 0.6B, eight warm short headlines averaged **1.13 seconds with Off and 0.71 seconds with On**. Seven started within one second with On. These measurements stop at the first audio sent to the player. Speakers and Bluetooth can add delay. In a separate trial, shorter MLX intervals produced the first samples sooner but filled an 800 ms test buffer more slowly on average. That buffer also ran dry during a stall, which is why the Mac uses three batches.
