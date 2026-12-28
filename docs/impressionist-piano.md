# PeekPal’s Impressionist Piano score

**One piano plays all three roles.** The difference is where the motion lives. Waterlines puts a steady pulse under changing chords. Reflected Light lets the chords hang in the air. In Swifts, one hand keeps moving while the other finishes a thought.

## Listen in concert order

| Movement | Activity | Recording | BPM | Meter | Bars in 1:36 |
|---|---|---|---:|---|---:|
| I | Working | [Waterlines](../app/plane/Waterlines.ogg) | 100 | 4/4 | 40 |
| II | Idle | [Reflected Light](../app/plane/ReflectedLight.ogg) | ≈75 | 3/4 | ≈40 |
| III | Airshow | [Swifts](../app/plane/Swifts.ogg) | 150 | 3/4 | 80 |

The [live player](guide.md#switch-views) can enter any movement at any point. The table gives a concert order that makes the slow movement a release between two different kinds of motion. The timing in Reflected Light flexes with the phrase. Its bar count describes the underlying pulse.

## Follow the harmony

The three pieces share D as a home and take different routes away from it. The times are listening landmarks in the recordings. Individual chord changes can fall on either side of a boundary.

| Time | Waterlines | Reflected Light | Swifts |
|---|---|---|---|
| 0:00 | D bass, A and E above it | D major colored by the seventh and ninth | The high A falls to E over a moving D chord |
| 0:19 | Chords move through F and E♭ | The broad opening gives way to darker chords | The pulse carries through a brighter F major passage |
| 0:38 | B♭ and F against D | The middle grows around B♭, then E♭ | A lower B♭ chord supports the upper figures |
| 0:48–0:58 | D returns at 0:58 | The opening color returns around 0:58 | D and the opening subject return early, at 0:48 |
| 1:17 | The contrasting chord figure returns over D | A brief swell over G opens into a much quieter ending | The fourth returns with a different continuation |
| Last bars | A bass points back to D | Held notes leave room for the opening | Motion over E and A leads back to the first downbeat |

## I · Waterlines

**The second idea comes home.** Listen at 0:19 for the change from individual notes to a series of chords. At 0:38 the harmony darkens, with F natural changing the color of D. The flowing opening returns at 0:58. At 1:17 the chord figure comes back over the home bass. That last event gives the movement its strongest link to [sonatina form](composition-brief.md#borrow-the-contrast-of-a-sonatina).

The first draft struck the chords in much the same way on each pass. In the revision the upper notes enter later or recede, leaving the lower part to answer. Between 0:21.6 and 0:24, energy in the 800–2,200 Hz band fell 6.1 dB while the low band rose 0.6 dB. Compare the reply at 0:26.4 with the one at 1:19.

## II · Reflected Light

**A slow movement in three broad parts.** The initial chords have room to decay. Follow the inner voice near 0:11, then the changes of color from 0:19 through 0:57. The return has longer silences and a short rise around 1:18. That makes the shape A–B–A′ even though the opening never comes back literally.

The loudest moment in the first recording was in Idle. Adjusting seven swells brought the loudest 400 milliseconds from −11.9 to −15.5 LUFS at the same integrated level. The 1:18 chord itself came down about 4.7 dB. The touch and decay elsewhere survive. This addresses the same problem we met in [Copacabana](bossa-nova.md#lessons-from-the-drafts), where softening the attack everywhere changed the instrument.

## III · Swifts

**A subject needs a continuation.** The original finale kept starting again after a brilliant run and a clipped bass answer. The new performance opens with A5 falling to E5 across two bars. Listen under the treble. The broken chords keep climbing while the top note rings. At 0:04.8 the lower voice continues the sentence. At 0:19 the music moves into a contrasting passage without stopping the pulse.

The first close return waits until **0:48**. The opening four bars are easy to recognize, but at 0:52.8 the bass turns toward B minor. A lighter episode follows at 0:58. At 1:17 the subject comes back with a different answer. This gives the movement a rondo-like shape. The repeated idea is short enough to leave room for the other hand.

| Opening vs. the next 4½ seconds starting at | First version | Revised |
|---|---:|---:|
| 0:04.8 | 0.90 | 0.73 |
| 0:09.6 | 0.76 | 0.40 |
| 0:14.4 | 0.75 | 0.36 |
| 0:48 | 0.82 | 0.99 |

The comparison uses nine half-second pitch profiles per excerpt, following the [Bossa Nova method](bossa-nova.md#how-we-checked). The first take is the stereo master and the revision is the decoded app recording. The high score at 0:48 is intentional. The test is whether it feels like a return after a journey.

## The descending fourth

In Waterlines, listen for A5 at 0:01.2 and E5 at 0:01.8. In Reflected Light, listen for the quieter A4 and E4 inside the harmony at 0:10.6–0:11.8. The connection is clearest in Swifts, where the treble states the fourth at 0:00 and 0:01.2. The same interval works as a reply, an inner voice and finally the beginning of a subject.

## Activity changes and levels

The nominal bars last 2.4 seconds in Waterlines and Reflected Light, and 1.2 seconds in Swifts. Rubato makes exact alignment less predictable in Idle. Try the 1.875-second fade into and out of Swifts at 0:18.3, 0:47.1 and 1:16.1. The middle example puts the early return to D against the other movements’ darker harmony.

| App Ogg | Integrated LUFS | Loudness range | Player gain |
|---|---:|---:|---:|
| Reflected Light | −22.9 | 8.4 LU | −3.1 dB |
| Waterlines | −23.0 | 6.2 LU | −3.0 dB |
| Swifts | −22.9 | 5.5 LU | −3.1 dB |

FFmpeg measured the complete 48 kHz stereo loops with `ebur128`. The [player](../app/plane/music.gd) brings each to −26 LUFS before volume controls. The phrase comparisons use the review masters unless indicated. Offline fades and loop seams were checked. The [long focus test and live listening with voice and effects](composition-brief.md#listening-test) remain open.
