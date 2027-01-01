# Tune the local headline model in PeekPal

Choose the smallest local chat model that keeps the facts straight and keeps up with your updates. If you want the original wording immediately, choose **Settings → Headlines → Headline source → Agent messages**. That skips model requests and gives you a baseline for comparison.

**Separate two waits.** The language model writes the headline. The voice engine reads it. If the right text is already on screen when the delay begins, [tune speech playback](tts-tuning.md) instead.

For a measured comparison on your hardware, give your coding agent the [LLM and speech tuning procedure](agent-tuning.md).

## Set up a fair comparison

Use a project with non-sensitive test messages. Note your current headline source, language, voice and message settings. The server and model selection apply across projects. Finish any updates you care about before switching models because switching clears pending work.

1. Open **Settings → Headlines**. For local Ollama, use `http://127.0.0.1:11434/v1` and leave the key blank. If you change the address, click **Apply and check**, then choose the model again.
2. Open **Headline source** and choose an installed local chat model. If the list is empty, start the server, check that a chat model is installed and reopen the menu. PeekPal does not download models. With another local server, check that it supports Chat Completions with JSON schema output.
3. Under **Settings → Messages**, pick **English** or **Chinese** under **Language** for a consistent comparison. Set **Your messages** to **Off** during the test to skip Echo’s extra request. Under **Voice**, turn off local playback and pause remote listening so speech cannot hold up the next item.

**Privacy check.** Use a server you trust to keep excerpts on this computer. A local proxy can forward them elsewhere. Live summaries can include recent requests, agent messages, activity counts and the previous story, even with **Your messages → Off**. Choose **Agent messages** to stop model requests.

## Compare two models on the same updates

In **Settings → Headlines**, choose **Agent messages**. In Plane, press **1** for the last hour or **2** for the last day. Pick five distinct updates you can recognize again. Include a plan, a completed result, a failure, a condition and a question. Write down the fact each headline must preserve.

| Original update | What a good headline preserves |
|---|---|
| “I’ll run the tests after the build finishes.” | The tests have yet to run. |
| “The update finished and all twelve checks passed.” | The work is complete and the count is correct. |
| “Twelve passed, two failed, and deployment is blocked.” | The failures still block deployment. |
| “The Mac fix is ready. Windows is still untested.” | The result applies only to Mac. |
| “Should I retry the upload or leave it paused?” | The user still has a decision to make. |

For each model, return to **Live**, select the model, then replay the same stretch. Keep the window and other workloads the same.

- Record the first wait separately. For subsequent updates, time **Writing headline…** until the sentence appears. Let replay advance naturally. Seeking skips intervening updates and adds a short wait.
- Count correct headlines, material errors and **Headline unavailable** results. An unavailable result counts as a failure even if replay moves on quickly.
- Compare the middle and longest warm waits. **Return to Live between runs.** Rewinding within one replay can reuse a previous headline, making a second pass look artificially fast.

| Model and context | First wait | Typical warm wait | Longest warm wait | Correct / 5 | Errors or unavailable |
|---|---|---|---|---|---|
| A | | | | | |
| B | | | | | |

Reject a model that turns plans into accomplishments, hides a blocker or invents approval. If both preserve the facts, choose the one with fewer long waits. If neither helps, keep **Agent messages**.

## Confirm the choice in Live

Replay sends one filtered agent update at a time, up to 300 characters. Live adds conversation context and tracks topics. Test a fresh progress update, a final answer and two updates close together. Tool activity alone won’t trigger a new headline. In Plane, tap a generated headline to compare it with the filtered original. Tap again to return.

Turn your usual voice back on and repeat. If headlines keep up until Qwen starts speaking, try **Kokoro** on the CPU before changing models. A paired phone or browser can keep speech generation active even with desktop playback off. On Mac, minimizing PeekPal with **⌘M** also reduces graphics use.

## Change one thing at a time

| Symptom | Next test |
|---|---|
| Only the first update after idle is slow | Compare the next two. At the default address PeekPal asks Ollama to preload the model and keep it loaded for ten minutes. It may still need to reload. |
| Short updates work but long ones lose details | Compare the same long update with a larger context on the server. Try 16K if the current context is smaller and memory permits. Recheck memory pressure and speech. Revert if accuracy stays the same or playback suffers. |
| The queue keeps growing | Switch **Your messages** from **Echo** to **Off**, then test a smaller chat model. Each progress message and final answer gets its own request. Display time and speech also hold the queue. |
| A live headline stays unchanged | Check a fresh agent update with **Agent messages**. A failed summary can leave the previous headline visible. Check model availability and structured output support before increasing context. |
| The headline language changes unexpectedly | Set **Messages → Language** explicitly. Automatic follows your latest message in Live and the agent update in Replay. Live questions can keep their original wording. |

Restore your preferred language, **Your messages** and voice settings. If you use Echo, test it last with a short harmless request. It adds a separate model call. Its acknowledgment confirms what PeekPal heard and says nothing about whether work has begun.
