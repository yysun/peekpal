# PeekPal’s Lo-Fi Hip-Hop score

**The bass ties the set together. The backbeat tells you what changed.** Night Shift leaves long gaps for the keys to ring. Open Tabs gives the bass a more active partner. Overpass lets the drums take a turn in front.

## Listen in concert order

| Movement | Activity | Recording | BPM | Bars in 1:36 | One bar |
|---|---|---|---:|---:|---:|
| I | Working | [Open Tabs](../app/plane/OpenTabs.ogg) | 100 | 40 | 2.4 s |
| II | Idle | [Night Shift](../app/plane/NightShift.ogg) | 80 | 32 | 3.0 s |
| III | Airshow | [Overpass](../app/plane/Overpass.ogg) | 120 | 48 | 2.0 s |

All three loops are in 4/4. This order borrows the [contrast of a sonatina](composition-brief.md#borrow-the-contrast-of-a-sonatina). In the app, activity can change halfway through any phrase.

## Follow the bass

Listen for A–D–G–C under the opening chords. One reading of the harmony is Am9–D9–Gmaj7–Cmaj9. The F major and E minor colors that follow soften the pull toward G. Near the end, B half-diminished and a suspended dominant on E point back to A minor.

| Time | Open Tabs | Night Shift | Overpass |
|---|---|---|---|
| 0:00 | Bass states the opening progression | Spaced chords over the same roots | Guitar answers over the faster beat |
| 0:24 | Hats pull back under sustained keys | F major opens the middle passage | The upper line moves toward E minor |
| 0:48 | A–D–G–C gives way to G–F–C–D | Bass descends A–G–F | A–F–C–D with a lower chord reply |
| 1:12 | Opening harmony with new accompaniment | A returns under a quieter answer | More space around the guitar |

These are landmarks heard in the stereo recordings. The changes in between can take different routes.

## I · Open Tabs

**The first draft had the same 80 BPM pulse as Idle.** Extra notes made it busier, but the backbeat still landed every 1.5 seconds. In the new take the backbeat lands every 1.2 seconds. Count four bars to 0:09.6. The next phrase takes the bass through F, D, E and C instead of restarting the opening.

At 0:24 the keys hold their notes longer. At 0:48 clipped chords trade accents with the bass. The home progression comes back at 1:12 with a different accompaniment. This departure and return give Working a longer shape than the drum pattern alone suggests.

## II · Night Shift

**The most literal repeat belongs in Idle.** The first four bars come back almost intact at 0:12. The gaps between drum hits let the chord tails carry the phrase. Follow the bass down at 0:48, then listen for how little of the original upper part returns at 1:12. We kept the first take.

## III · Overpass

**The drums get two bars to answer.** The guitar used to announce each return. At 0:32 it now recedes while the bass and drums continue. The keys enter just after 0:36. Listen for a lower response near 0:49 and a shorter guitar appearance at 1:12. These exchanges give the finale its lift without asking a single riff to sustain it.

Across 0:32–0:36, energy in the 200–800 Hz band fell 23.6 dB in the revision. The bass band changed by −0.3 dB and the 5–8 kHz band by +0.3 dB. The beat stays present through the break.

## The descending fourth

In Open Tabs the bass drops from A2 to E2 within the first two seconds. Night Shift hides the same drop around 1:14.3–1:15.2. Overpass puts A4–E4 in the opening guitar pickup. Moving the interval between registers keeps the family resemblance without giving every piece the same tune.

## How much of the opening comes back?

| First eight seconds compared with | First take | App arrangement |
|---|---:|---:|
| Open Tabs after four bars | 0.99 | 0.81 |
| Open Tabs at 1:12 | 0.87 | 0.92 |
| Night Shift after four bars | 0.99 | 0.99 |
| Night Shift at 1:12 | 0.50 | 0.50 |
| Overpass at 0:32 | 0.95 | 0.90 |
| Overpass at 0:48 | 0.67 | 0.65 |
| Overpass at 1:12 | 0.89 | 0.88 |

The comparison uses sixteen half-second pitch profiles per excerpt from the WAV masters, following the [Bossa Nova method](bossa-nova.md#how-we-checked). Four bars of Open Tabs took 12 seconds in the first take and 9.6 seconds in the revision. The early repeat is less literal and the late return is clearer. Overpass shows why pitch similarity alone cannot predict fatigue. Removing the guitar for two bars makes a conspicuous difference while the bass keeps the pitch score high.

## Activity changes and levels

The grooves share a beat every three seconds and a downbeat every twelve seconds. The [player](../app/plane/music.gd) starts a 1.875-second fade whenever activity changes. Try all three pairs at 0:14.25, away from a shared downbeat. Then compare Night Shift ↔ Open Tabs at 0:23.15, Open Tabs ↔ Overpass at 0:31.06 and Night Shift ↔ Overpass at 1:11.1. The two faster grooves are where a second beat is easiest to hear during the fade.

| App Ogg | Integrated LUFS | Loudness range | Player gain |
|---|---:|---:|---:|
| Night Shift | −22.9 | 3.9 LU | −3.1 dB |
| Open Tabs | −23.0 | 2.8 LU | −3.0 dB |
| Overpass | −23.0 | 3.7 LU | −3.0 dB |

FFmpeg measured the complete 48 kHz stereo loops with `ebur128`. The gains bring them to −26 LUFS before volume controls. We checked offline fades in both directions. The [20-minute focus test and live check with voice and effects](composition-brief.md#listening-test) remain open.
