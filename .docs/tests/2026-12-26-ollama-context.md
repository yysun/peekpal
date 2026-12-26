# Does PeekPal need to read the README?

**Decision from this trial:** Drop README access for headlines. Skip a replacement project brief. Decide separately whether Living Type should keep its project introduction. No runtime changes were made.

## Comparison

44 local calls to Ollama gemma4:e4b (digest prefix eb2177adf764), temperature 0, using PeekPal's story request builder, response schema and merge code at bf493a3. All 44 headlines passed the app's acceptance checks. No real user chats were used.

Each of four sample projects (PeekPal, hiking maps, theater cues, groceries) supplied five updates, including one Chinese request. Each pair used the same short chat. The first pair per project started empty. Later pairs had a fixed prior headline and topic from the first task to isolate the effect of the description. Neither paired variant requested a generated description. One added a hand-written, accurate one-sentence project description. The other omitted it. This tests the value of a good description, not how reliably a model can infer one.

Each first update also ran through the existing initial request with a project name, short sample README and a required project description in the response. This compares the complete startup behavior. It cannot isolate the README text from the output schema.

I reviewed the headlines with variant names hidden, favoring the result, scope and caveats over wording. One reviewer, one run per input. The counts are directional.

| Compared with no description | Better | Tied | Worse | Threshold set before testing |
| --- | ---: | ---: | ---: | --- |
| One sentence on every request | 3 | 15 | 2 | At least 4 net wins without added errors |
| Current README startup | 1 | 2 | 1 | At least 2 wins without added errors |

14 of 20 pairs matched exactly. The phone voice check was a wording tie. The brief preserved the fade ending, private-comment exclusion and clock-change condition. Without it, the duplicate fix and partial scan result were clearer. The README startup also preserved the fade ending but was less explicit about retaining one copy. All four README requests yielded usable project introductions.

Both paired variants updated topics 15 times. Both repeated the prior headline twice, missing early fireworks and a plan to compare logs. A tie can still be wrong. Median prompt sizes were 894 tokens without a description and 916 with one.

## What removal changes

Living Type gives the introduction up to eight seconds of visible time. Dropping it affects that view. Keep existing saved stories readable. If the introduction matters, test a chat-only introduction separately. Before removing access, check that a fresh project and a language switch both skip README discovery and that saved topics still restore.
