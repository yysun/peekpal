# Composition brief for a new PeekPal set

Write three tracks that sound like they belong together. **A listener looking away from the screen should hear when work starts, pauses or intensifies.** Any track can play first, continue on its own or give way to either of the others mid-phrase.

## Give each track a job

| Track | When it plays | Musical aim |
|---|---|---|
| Idle | No active turns | Leave space. Give the listener something recognizable even in the quietest passage. |
| Working | One active turn | Establish a pulse that can sustain concentration. Vary the phrasing over repeated patterns. |
| Airshow | Two or more active turns or a manual show | Make the lift audible at the same playback level. Try a wider register, quicker figures or a change of instrumentation. |

Choose one idea that survives all three arrangements, such as a melodic call, bass groove or distinctive sound. Let each track develop that idea and bring it back in a way the listener can recognize. Choose a showcase order that gives the three pieces a satisfying arc. Live playback must work in any order.

### Borrow the contrast of a sonatina

Think of the set as three movements of one piece. Working establishes a groove, Idle releases the tension and Airshow gives the ensemble a lift. Try that order for a showcase. In the app, **the change of activity should be clear by the end of a fade**, even halfway through a movement at matched loudness.

Give each movement its own pace, phrase lengths and balance of instruments. Different tempos can help. At a shared tempo, change how often notes land, how long they ring and which players answer. The contrast works across genres without requiring classical sonata form.

**Test the roles before finishing the arrangements.** Shuffle short excerpts from the middle of all three drafts at matched loudness. If listeners place the proposed finale in Working, try it there. Build the lift in Airshow with a more active rhythm section and shorter replies. Repeat the blind comparison before settling on tempos or titles.

## Keep the music in the background

**Make the character easy to recognize and the tune hard to memorize.** Let listeners recognize the activity by its pulse, texture and blend of instruments. Keep the pleasure of repeated listening in the harmony, counterpoint and small changes of emphasis.

- **Establish a subject.** Give the opening gesture a direction and let the next phrase finish the thought. A two-note motif can start it. Listen past the first few bars. If the music keeps restarting, carry one voice across the break and save the full return for later.
- **Share the lead.** Let one instrument start a thought, another echo part of it and a third finish it. A bass pickup or a change inside a chord can answer as clearly as a melody.
- **Vary the reply.** Change who answers, how long they wait and which way the phrase moves. Sometimes leave the question open. A predictable exchange can become a hook of its own.
- **Vary the return.** Keep the groove familiar while the parts change around it. If listeners can anticipate every entrance, try a second pass with different voicings, handoffs and rests before the loop repeats.

**Edit the part first.** If a guitar line dominates, shorten it and let another player answer. Moving the whole line to piano can leave the same solo problem. If the piano stands out, try fewer strikes, quieter playing or a different voicing. Compare the same bars before and after at matched loudness. Keep the natural attack if softening it makes the instrument sound artificial.

Compare the opening and each return side by side. If you can predict the next entrance, keep the harmonic arrival and change who plays through it. In [Voo Livre](bossa-nova.md#before-and-after), the bass lands on time while percussion takes two bars before the chords return. Listen for whether the new break becomes a hook itself.

### Balance music, effects and voice

Spoken headlines take priority. Event sounds should be easy to recognize alongside the music, and the music should remain audible beneath both. Keep that balance through the busiest Airshow passage and across fades.

Measure integrated loudness over each complete Ogg loop with FFmpeg `ebur128`. Record the measured value in the [player’s loudness table](../app/plane/music.gd). The player uses **−26 LUFS** as its music reference before track adjustments and volume controls. Judge the balance with speech and effects by ear in the live mix. If one instrument masks a word or a cue, adjust that part first.

## The PeekPal motif (optional)

When it suits the music, echo PeekPal’s two-note call, **A down to E**. Keep the descending perfect fourth when transposing it, for example from C down to G. Adapt the rhythm, instrumentation and articulation to the genre. A quiet bass figure or a brief reply to the melody can carry the signature. Let it reward recognition without demanding attention.

This is a creative preference. Feel free to leave the call out of any track or the entire set. If you describe it in a listening guide, check that the notes sound like a connected gesture in the full mix. A and E in adjacent chords can be coincidental.

## Compose for transitions

The [player](../app/plane/music.gd) keeps the loops on a shared clock. When activity changes, the incoming track fades in at its current position. A listener may enter halfway through a solo and never hear the introduction.

- **Plan the overlap.** The usual crossfade lasts 1.875 seconds, one bar at 128 BPM. Shared downbeats can hide competing pulses between them. Start fades just before a break and again just before the ensemble comes back. If two beats compete, thin one percussion pattern and retest both directions.
- **Choose the tempo to suit the music.** A common tempo and meter make rhythmic handoffs easier. Different tempos can work too. The [Ambient set](ambient.md) fits 40, 48 and 60 bars into the same 96 seconds.
- **Allow open endings.** Give the main phrase a sense of arrival, then leave space for a pickup, a turnaround or a lingering texture that carries into the next pass.

## Examples by genre

These are starting points for new sets. The linked guides describe the existing recordings.

### Orchestral

*An Adaptive Sonatina in Three Movements* could share one motif across a fast–slow–fast showcase. Keep the [current orchestral set’s](orchestral.md) common pulse and vary the articulation and density of the strings.

1. **Working · Allegro.** Use abbreviated sonata form. Introduce a second theme in a contrasting key, then bring both themes back in the home key. Let the return settle before the open ending.
2. **Idle · Andante.** Use ternary form (ABA). Let the winds answer a quiet string melody in the middle section before the strings return.
3. **Airshow · Allegro vivace.** Use rondo form (ABACA). Bring back a bright refrain between two contrasting episodes and at the close.

Plan key changes across all three movements so a switch during the contrasting theme still works.

### Jazz Funk

Build a head–solos–head showcase over a shared bass groove and chord changes. Idle states the tune in short keyboard phrases. Working trades brief improvised answers between instruments. Airshow brings the tune back in soft horn harmony. Let the [rhythm section](jazz-funk.md) carry the energy throughout.

### Bossa Nova

The [Bossa Nova set](bossa-nova.md) uses three two-minute loops in 4/4. Each step up adds rhythmic activity at the same listening level.

| Activity | Track | BPM | Bars | What carries the pulse |
|---|---|---:|---:|---|
| Idle | Café Brasileiro | 96 | 48 | Soft brushes and bass leave space for guitar and electric piano to trade offbeats. |
| Working | Copacabana | 120 | 60 | A rounded bass pulse and pandeiro carry short guitar and electric piano replies. |
| Airshow | Voo Livre | 168 | 84 | Samba percussion and bouncing bass drive short exchanges between high and low strings. |

Every ten seconds, the tracks reach a downbeat together after four, five and seven bars respectively. Bring the harmony together there, vary the replies in between and check switches away from those shared downbeats too.

### Impressionist

Let the finale develop an idea from Working. In [Swifts](impressionist-piano.md#iii--swifts), the rising bass and falling fourth from Waterlines move from 100 to 150 BPM. Both pieces reach the chord passage at 0:19 and return home at 0:58. Swifts fills the gaps between chords with quick runs passed from hand to hand. Keep the shared landmarks and vary what happens between them.

Check the loudest individual chords as well as the average level. In Reflected Light, the chord at 1:18 stood out even at matched loudness. Reduce the exposed swell locally and preserve the attack and decay elsewhere.

### Lo-Fi Hip-Hop

Count the recorded backbeats before assigning roles. The first [Open Tabs](lo-fi-hip-hop.md#i--open-tabs) shared Night Shift’s 80 BPM pulse. Its new 100 BPM groove sits between Night Shift and Overpass at 120 BPM. Keep the bass recognizable across the set and vary who answers it. Compare four bars with four bars when the tempo changes.

### Retro Synth

Write variations on a short synth call. Idle leaves gaps between calls. Working fills them with a moving bass and arpeggio. Airshow splits the call into faster replies. Try the [existing set’s approach](retro-synth.md) of doubling the arpeggio speed while keeping the melody in place.

### Ambient

Let a single texture evolve. Idle introduces a slow swell. Working reveals a soft pulse inside it. Airshow spreads the same sound across a wider register with a quicker shimmer. If the tempos differ, sustain a shared tone through the changes.

### Rock

Build an instrumental suite around a guitar riff. Idle picks out its outline on clean guitar. Working locks the riff to bass and drums. Airshow opens up the chords and adds a high guitar answer. Leave room for the bass to carry the riff when the guitars trade places.

### Electronic

Develop a dance arrangement around a repeating synth figure. Idle lets it drift through a filter. Working adds a steady kick and syncopated bass. Airshow opens the filter and adds a counterline. Make the lift audible even to someone who joins after the build.

## Listening test

1. Loop each track for 20 minutes while reading or coding. Check the seam. Can you recognize the activity but still find it hard to hum a whole phrase? Mark any entrance that repeatedly distracts you. Pitch similarity can help locate passages to compare, but only listening can tell you whether repetition gets tiring.
2. In live Plane, use the [desktop defaults](../app/common/settings.gd) of 40% Main and 100% each for Music, Sound effects and Voice. Enable voice for the test. With engine and wind audible, listen for a message or commit cue and a spoken headline during each activity. Repeat during a crossfade. Can you follow every word and recognize the cue without adjusting the sliders?
3. Test Idle ↔ Working, Working ↔ Airshow and Airshow ↔ Idle in both directions. Try all six transitions mid-phrase and again at the biggest harmonic or rhythmic change. Listen for competing bass lines, clashing chords and doubled beats. Record offline and live results separately.
4. Hide the activity label and start at different points in each track. Can a listener identify the new activity by the end of each fade without hearing a volume jump, a clash or a stumble in the pulse? If two movements blur together, change their phrasing, instrumentation or pace and compare again at matched loudness.
5. Play the three tracks in showcase order. Listen for the shared idea, how it changes and where the performance comes to rest.
