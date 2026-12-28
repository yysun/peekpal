# PeekPal’s Impressionist score

**One piano plays all three roles.** The difference is where the motion lives. Waterlines puts a steady pulse under changing chords. Reflected Light lets the chords hang in the air. Swifts takes the rising bass and falling fourth from Waterlines and sets them in motion at 150 BPM.

## Listen in concert order

| Movement | Activity | Recording | BPM | Meter | Bars in 1:36 |
|---|---|---|---:|---|---:|
| I | Working | [Waterlines](../app/plane/Waterlines.ogg) | 100 | 4/4 | 40 |
| II | Idle | [Reflected Light](../app/plane/ReflectedLight.ogg) | ≈75 | 3/4 | ≈40 |
| III | Airshow | [Swifts](../app/plane/Swifts.ogg) | 150 | 4/4 | 60 |

The [live player](guide.md#switch-views) can enter any movement at any point. The table gives a concert order that makes the slow movement a release between two different kinds of motion. The timing in Reflected Light flexes with the phrase. Its bar count describes the underlying pulse.

## Follow the harmony

The three pieces share D as a home and take different routes away from it. The times are listening landmarks in the recordings. Individual chord changes can fall on either side of a boundary.

| Time | Waterlines | Reflected Light | Swifts |
|---|---|---|---|
| 0:00 | D bass, A and E above it | D major colored by the seventh and ninth | A quick sweep from D under the A–E reply |
| 0:19 | Chords move through F and E♭ | The broad opening gives way to darker chords | Runs weave between chords over F and E♭ |
| 0:38 | B♭ and F against D | The middle grows around B♭, then E♭ | B♭ over F opens a darker passage |
| 0:58 | The rising bass returns on D | The opening color returns | D returns with a lighter treble reply |
| 1:17 | The contrasting chord figure returns over D | A brief swell over G opens into a much quieter ending | Offbeat chords lead into the final sweep over A and D |
| Last bars | A bass points back to D | Held notes leave room for the opening | Motion over E and A leads back to the first downbeat |

## I · Waterlines

**The second idea comes home.** Listen at 0:19 for the change from individual notes to a series of chords. At 0:38 the harmony darkens, with F natural changing the color of D. The flowing opening returns at 0:58. At 1:17 the chord figure comes back over the home bass. That last event gives the movement its strongest link to [sonatina form](composition-brief.md#borrow-the-contrast-of-a-sonatina).

The first draft struck the chords in much the same way on each pass. In the revision the upper notes enter later or recede, leaving the lower part to answer. Between 0:21.6 and 0:24, energy in the 800–2,200 Hz band fell 6.1 dB while the low band rose 0.6 dB. Compare the reply at 0:26.4 with the one at 1:19.

## II · Reflected Light

**A slow movement in three broad parts.** The initial chords have room to decay. Follow the inner voice near 0:11, then the changes of color from 0:19 through 0:57. The return has longer silences and a short rise around 1:18. That makes the shape A–B–A′ even though the opening never comes back literally.

The loudest moment in the first recording was in Idle. Adjusting seven swells brought the loudest 400 milliseconds from −11.9 to −15.5 LUFS at the same integrated level. The 1:18 chord itself came down about 4.7 dB. The touch and decay elsewhere survive. This addresses the same problem we met in [Copacabana](bossa-nova.md#lessons-from-the-drafts), where softening the attack everywhere changed the instrument.

## III · Swifts

**Swifts turns Waterlines into a fast finale.** The bass rises through D, A, E and F♯ while the upper voice falls from A to E. Listen for G♯ against D and C natural in the opening. The hands move in opposite directions, then trade short runs as the bass changes underneath them.

At **0:19**, compare the two movements. Waterlines leaves space between chord replies. Swifts fills that space with sixteenth notes. Both turn toward B♭ at **0:38** and bring the opening back at **0:58**. At **1:17** the chords take the lead again. The last two bars thin out over A and E, ready for the bass to start climbing again.

### What changed in the drafts

The earlier finale had the same 150 BPM marking. Its three-beat figures kept drawing attention to the start of each phrase. We kept the speed, moved into the same four-beat meter as Waterlines and built a new performance around its subject. Short passages from the Waterlines recording, brought up to the new tempo, reinforce the opening and answer it on the return.

The fastest runs can still pull attention away from the bass. On the second pass at 0:09.6 we brought the middle voice forward. At 0:41.3–0:41.8 we eased one exposed treble flourish. At matched loudness, energy in the 800–2,200 Hz band there fell about 5.7 dB while the 50–200 Hz band changed by 0.6 dB. The comparison uses the first 96 seconds of the unedited performance and the decoded app loop, following the [Bossa Nova measurement method](bossa-nova.md#how-we-checked).

## The descending fourth

Listen for A5 and E5 around 0:01.2 and 0:01.8 in Waterlines. In Swifts the same gesture arrives around 0:00.8 and 0:01.2. The notes overlap as the upper voice moves on. In Reflected Light the quieter A4 and E4 sit inside the harmony at 0:10.6–0:11.8.

## Activity changes and levels

Waterlines and Swifts meet on a downbeat every **4.8 seconds**, after two bars of Waterlines and three of Swifts. Each 19.2-second section gives them eight and twelve bars respectively. Reflected Light has a nominal 2.4-second bar, with more freedom in the timing.

Try the 1.875-second fade in both directions at 0:18.3, 0:56.7 and 1:16.1. These changes cross the chord entrance, the return to D and the start of the finale. For a switch between shared downbeats, listen around 0:40.6 as the high notes of Swifts come through.

| App Ogg | Integrated LUFS | Loudness range | Player gain |
|---|---:|---:|---:|
| Reflected Light | −22.9 | 8.4 LU | −3.1 dB |
| Waterlines | −23.0 | 6.2 LU | −3.0 dB |
| Swifts | −23.0 | 3.9 LU | −3.0 dB |

FFmpeg measured the complete 48 kHz stereo loops with `ebur128`. The [player](../app/plane/music.gd) brings each to −26 LUFS before volume controls. The phrase comparisons use the review masters unless indicated. Offline fades and loop seams were checked. The [long focus test and live listening with voice and effects](composition-brief.md#listening-test) remain open.
