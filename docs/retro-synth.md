# PeekPal’s Retro Synth score

The melody enters at the same eight points in every loop. **The arpeggio doubles in speed at each change of state.** Working adds drums and a moving bass. Airshow keeps that bass rhythm and splits the main A–E call into AA–EE.

| Track | Bass attacks per bar | Arpeggio notes per beat | Arpeggio notes per bar | Lead attacks per loop |
|---|---:|---:|---:|---:|
| [Idle · Moonrise](../app/plane/Moonrise.ogg) | 2 | 1 | 4 | 16 |
| [Working · Orbit](../app/plane/Orbit.ogg) | 8 | 2 | 8 | 16 |
| [Airshow · Supernova](../app/plane/Supernova.ogg) | 8 | 4 (2 on beat 64) | 16 (14 in bar 16) | 28 |

## Crossfades

The shared parts reinforce each other when two loops overlap. At the same clock position, the full stereo recordings have correlations of 0.55 for Moonrise and Orbit, 0.44 for Moonrise and Supernova, and 0.84 for Orbit and Supernova. The desktop, phone and browser players use those values to reduce the gain during the overlap. Each recording keeps its usual level when playing alone.

## Three listening timelines

Count **64 beats in 16 bars** at 128 BPM in 4/4, as in the [Orchestral score](orchestral.md#three-listening-timelines). Each playing position spans one beat. The bass note row names the root at the start of each bar.

- **A** marks A–E and **B** marks B–F♯, each played as two eighth notes. **P** marks the paired AA–EE in four sixteenths. Each call fits inside one beat.
- **◆** marks a short F♯ on the second half of the indicated beat. **◈** marks Orbit’s A–F♯ reply across both halves of beat 56. Lead counts exclude these replies, octave doubles and echoes.
- **●** marks a bass attack. **━** means the pattern continues. **↑** marks a bass octave jump on the second half of the beat.
- **░** and **▓** show the two arpeggio orders. The spacing stays constant. **½** marks a beat where only the first two sixteenths sound new arpeggio notes.

### Idle · Moonrise

```text
Beat                  │1   5   9   13  17  21  25  29  33  37  41  45  49  53  57  61  │
Bar                   │1   2   3   4   5   6   7   8   9   10  11  12  13  14  15  16  │
Phrase                │Call + shift    Call + return   Arpeggio shifts Return + loop   │
Bass note             │A   D   B   E   A   D   B   A   A   D   B   E   A   D   B   A   │
Bass · 2 per bar      │● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● ● │
Arpeggio · 4 per bar  │░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
Bell lead             │  A       B       A       A       A       B       A       A     │
Bell reply · offbeat  │       ◆               ◆               ◆               ◆        │
```

The bass plays on the first and third beats of each bar. A soft bell enters with the second bass attack on **beat 3**. A quieter F♯ answers on **beat 8 &**, the offbeat just before beat 9. The lead shifts to B–F♯ on beat 11. Beats 13–16 have no new lead attack.

Listen to **beats 1–4 and 33–36**. Over the same A bass, the arpeggio plays A–E–C♯–G♯ the first time and E–C♯–G♯–E the second. The two-note call stays in place against a different moving line. There are no drums.

### Working · Orbit

```text
Beat                  │1   5   9   13  17  21  25  29  33  37  41  45  49  53  57  61  │
Bar                   │1   2   3   4   5   6   7   8   9   10  11  12  13  14  15  16  │
Phrase                │Call + shift    Call + return   Arpeggio shifts Return + loop   │
Bass note             │A   D   B   E   A   D   B   A   A   D   B   E   A   D   B   A   │
Bass · 8 per bar      │━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━│
Arpeggio · 8 per bar  │░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
Drums · 1-bar loop    │━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━│
Synth lead            │  A       B       A       A       A       B       A       A     │
Bell reply            │       ◆               ◆               ◆               ◈        │
```

The bass and bell arpeggio both move in eighth notes. The arpeggio alternates registers while a sawtooth lead takes over the call. A one-bar drum pattern repeats throughout. The synth layers dip briefly by 29% on each beat to leave room for the drums.

On **beat 56** the bell plays A on the beat and F♯ on the offbeat (◈). The first three replies stay on the offbeat alone. This gives the last reply a descending shape before the lead returns on beat 59.

Compare **beats 9–16 and 41–48**. The same B–F♯ call lands on beats 11 and 43, followed by a bar where the drums and arpeggio carry the motion. The change in arpeggio order is easy to hear in the space after each call.

### Airshow · Supernova

```text
Beat                  │1   5   9   13  17  21  25  29  33  37  41  45  49  53  57  61  │
Bar                   │1   2   3   4   5   6   7   8   9   10  11  12  13  14  15  16  │
Phrase                │Call + shift    Call + return   Arpeggio shifts Return + loop   │
Bass note             │A   D   B   E   A   D   B   A   A   D   B   E   A   D   B   A   │
Bass · 8 per bar      │━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑━↑│
Arpeggio · 16 / 14    │░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓½│
Drums · 1-bar loop    │━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━│
Synth lead            │  P       B       P       P       P       B       P       P     │
Octave bell           │  A       B       A       A       A       B       A       A     │
Bell reply · offbeat  │       ◆               ◆               ◆               ◆        │
```

The bass keeps Orbit’s eight attacks per bar. Hits 4 and 8 jump an octave, on the offbeats after beats 2 and 4 of each bar. The arpeggio doubles to four notes per beat through beat 63. The drums are brighter and the synth layers dip by 46% on each beat.

**Only the main synth repeats the A and E.** Each repeated attack plays at 73% of the first attack’s amplitude. The octave bell keeps the original pair. On beats 11 and 43, both parts play B–F♯ as eighth notes. Six four-note calls and two two-note calls give 28 lead attacks.

```text
Subdivision             1    e    &    a
Orbit · beat 3          A    ·    E    ·
Supernova · beat 3      A    A    E    E
Octave bell · beat 3    A    ·    E    ·
Both · beat 11          B    ·    F♯   ·
```

**Beat 64 leaves half a beat open.** The arpeggio plays A and C♯, then skips E and C♯. That gives bar 16 fourteen arpeggio attacks and the loop 254. The bass still jumps an octave on the offbeat. The drums and echoes carry the pulse into beat 1.

```text
Beat                 64   e    &    a   │ 1    e    &    a
Arpeggio             A    C♯   ·    ·   │ A    E    C♯   G♯
Bass                 A    ·    A↑   ·   │ A    ·    A    ·
```

## How the phrases connect

| Beats | What carries the phrase |
|---|---|
| 1–16 | The first call on 3, the reply on 8 & and the shifted call on 11 establish the pattern. |
| 17–32 | The lead returns on 19 and 27. The reply on 24 & connects two A–E calls. |
| 33–48 | The bass progression repeats. The arpeggio starts on the third chord voice. The lead repeats the opening shape on 35 and 43. |
| 49–64 | The last reply on 56 & connects the calls on 51 and 59. The backing carries the loop through bar 16. |

The four-note pad enters 0.16 beat before each bar and lasts 4.6 beats, overlapping the next chord. Lead and arpeggio echoes follow after ¾ and 1½ beats. A filtered layer from Orchestral Idle carries its wind accents underneath all three mixes.

### Listen across the loop

Play **beats 53–64 → 1–8**. The bass holds the same root across bars 16 and 1. The arpeggio resets on beat 1, and the lead waits until beat 3. That leaves the opening recognizable even when the loop boundary passes quietly.

## Composition review

| Track | Decision | What to listen for |
|---|---|---|
| Moonrise | Keep the arrangement. | The changing bell pattern gives the second half movement while the long gaps keep the call in the background. |
| Orbit | Keep the A–F♯ reply on beat 56. | The answer echoes the lead shape while the bass and drums continue unchanged. |
| Supernova | Keep AA–EE and the half-beat gap on 64. | Listen across beats 57–64 → 1–4. The arpeggio returns on beat 1 and the main call follows on beat 3. |

## How we checked the recordings

We checked attack counts against the arrangement and the paired-lead edit. At 48 kHz, stereo waveform correlation exceeded 0.9997 for both Orbit against its A–F♯ render and Supernova against its approved loop preview. The whole mix in both Orbit and Supernova has a strong four-pulse subdivision in every two-bar window. Drums and echoes contribute, so we used the arrangement to count each part.

The tables use the [Orchestral measurement method](orchestral.md#how-we-checked-the-recordings). Low covers 50–200 Hz, mid covers 500–1,600 Hz and high covers 5–8 kHz. Each value covers a bar and rounds to the nearest dB relative to the strongest bar in that row. A row of zeros can still contain small changes.

### Moonrise measurements

```text
Beats         1–16            |  17–32           |  33–48           |  49–64
Bar           1   2   3   4   |  5   6   7   8   |  9   10  11  12  |  13  14  15  16
Low dB        0   0   0   0   |  0   0   0   0   |  0   0   0   0   |  0   0   0   0
Mid dB        -2  -6  0   -6  |  -2  -6  -2  -5  |  -2  -5  0   -6  |  -2  -5  -2  -5
High dB      -16 -14  -7 -17  |  -8 -14  -7 -17  |  -8 -10  0  -13  |  -2 -10  -3 -13
```

The low band varies by 0.4 dB. The midrange spans 6.1 dB, with its strongest bars at 3 and 11.

### Orbit measurements

```text
Beats         1–16            |  17–32           |  33–48           |  49–64
Bar           1   2   3   4   |  5   6   7   8   |  9   10  11  12  |  13  14  15  16
Low dB        0   0   -2  -1  |  0   0   -2  0   |  0   0   -2  -1  |  0   0   -1  0
Mid dB        -2  -5  0   -5  |  -2  -5  -1  -5  |  -2  -4  0   -5  |  -2  -4  -2  -5
High dB       -1  -1  0   -2  |  -1  -1  -1  -2  |  -2  -1  0   -2  |  -1  -1  -1  -2
```

The midrange falls about 5 dB from bar 3 to 4 and again from bar 11 to 12. The high band varies by 1.9 dB.

### Supernova measurements

```text
Beats         1–16            |  17–32           |  33–48           |  49–64
Bar           1   2   3   4   |  5   6   7   8   |  9   10  11  12  |  13  14  15  16
Low dB        0   0   -2  -1  |  0   0   -2  0   |  0   0   -2  -1  |  0   0   -2  0
Mid dB        -2  -5  0   -5  |  -2  -5  -2  -5  |  -2  -4  -1  -4  |  -2  -4  -1  -5
High dB       0   0   0   -1  |  0   -1  0   0   |  0   0   0   0   |  0   0   0   0
```

The high band varies by only 0.6 dB. The bass lifts and paired lead attacks change the rhythm within each bar.
