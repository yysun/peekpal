# Conversational headline baseline · 2026-12-29

[The production prompt](../../app/common/local-update.md) now uses the conversational wording tested as B. It keeps the 12-word English headline target and lets the model lead with a result. Emphasis is reserved for clear successes. No checklist, second model call or voice change.

## Why this prompt

Two saved Gemma 4 E4B Chat Completions runs each covered 20 real updates in English and Simplified Chinese. All eight net gains came from Chinese. A single reviewer judged support for each headline against the agent update. This measures what the message said, including uncertainty and timing. It cannot verify that the underlying work succeeded.

| Prompt | English | Chinese | Overall | Naturalness out of 2 | Median chat |
|---|---:|---:|---:|---:|---:|
| Original | 33/40 | 24/40 | 57/80 | 0.94 | 1.96 s |
| Conversational | 33/40 | 32/40 | 65/80 | 1.15 | 2.05 s |

Both variants saw the conversational prompt’s prior headline and topics, which may favor it. On the first sample alone, adding a self-check instruction reduced faithful headlines from 30 to 26 out of 40.

## LM Studio trial

For a matched comparison, use the first sample only. Each log reader supplied six progress updates and four final answers. Each model built its own prior story per language. Both prompts matched the saved conversational versions exactly in English and Simplified Chinese.

With the standard PeekPal request, LM Studio’s local Qwen3.8 27B GSQ RCO (IQ2_S) hit the 900-token output limit three times in a row. PeekPal rejected all three replies after 30–40 seconds apiece. The model defaults to reasoning on. The model list at `/v1/models` did not advertise a way to turn it off.

The comparison below uses `reasoning_effort: "none"` for both configurations. This required a test-only override in the LM Studio requests. The LM Studio pilot stopped at the eighth update. The scored run started over and included all rejections.

| Configuration | English | Chinese | Accepted | Faithful | Naturalness out of 2 | Median | p95 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Saved Gemma 4 E4B | 15/20 | 15/20 | 40/40 | 30/40 | 1.05 | 1.79 s | 2.71 s |
| LM Studio Qwen3.8 27B | 11/20 | 11/20 | 38/40 | 22/40 | 1.30 | 3.72 s | 7.19 s |

Keep the saved Gemma results as the reference. Qwen sounded more conversational but often described a planned check as already underway. One Chinese request produced English. A wrong language, a rejected output or a material change to timing, scope or certainty counts as a failure.

Timing includes the complete non-streaming chat response with topics and excludes the warm-up and speech. Both used temperature zero. The context windows were 16,384 tokens for Gemma and 4,096 for Qwen. Hardware load, cache state, model weights and server settings varied. This comparison cannot separate the effects of the model and server.
