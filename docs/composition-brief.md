# Composition brief for a new PeekPal set

Write three tracks that sound like they belong together. **A listener looking away from the screen should hear when work starts, pauses or intensifies.** Any track can play first, continue on its own or give way to either of the others mid-phrase.

## Give each track a job

| Track | When it plays | Musical aim |
|---|---|---|
| Idle | No active turns | Leave space. Give the listener something recognizable even in the quietest passage. |
| Working | One active turn | Establish a pulse that can sustain concentration. Vary the phrasing over repeated patterns. |
| Airshow | Two or more active turns or a manual show | Make the lift audible at the same playback level. Try a wider register, quicker figures or a change of instrumentation. |

Choose one idea that survives all three arrangements, such as a melodic call, bass groove or distinctive sound. Let each track develop that idea and bring it back in a way the listener can recognize. Choose a showcase order that gives the three pieces a satisfying arc. Live playback must work in any order.

## Keep the music in the background

**Give each activity a distinct feel without demanding attention.** Build interest through harmony, inner voices, rhythmic variation and changes of texture. Let a melody surface briefly, then pass it between instruments or fold it back into the accompaniment. If the same solo, bright accent or dramatic entrance pulls the listener away from work on every pass, soften it or write more space around it.

### Balance music, effects and voice

Spoken headlines take priority. Event sounds should be easy to recognize alongside the music, and the music should remain audible beneath both. Keep that balance through the busiest Airshow passage and across fades.

Measure integrated loudness over each complete Ogg loop with FFmpeg `ebur128`. Record the measured value in the [player’s loudness table](../app/plane/music.gd). The player uses **−26 LUFS** as its music reference before track adjustments and volume controls. Judge the balance with speech and effects by ear in the live mix. If one instrument masks a word or a cue, adjust that part first.

## The PeekPal motif (optional)

When it suits the music, echo PeekPal’s two-note call, **A down to E**. Keep the descending perfect fourth when transposing it, for example from C down to G. Adapt the rhythm, instrumentation and articulation to the genre. A quiet bass figure or a brief reply to the melody can carry the signature. Let it reward recognition without demanding attention.

This is a creative preference. Feel free to leave the call out of any track or the entire set.

## Compose for transitions

The [player](../app/plane/music.gd) keeps the loops on a shared clock. When activity changes, the incoming track fades in at its current position. A listener may enter halfway through a solo and never hear the introduction.

- **Plan the overlap.** The usual crossfade lasts 1.875 seconds, one bar at 128 BPM. Listen for competing bass lines, clashing chords and doubled beats throughout the overlap.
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

### Retro Synth

Write variations on a short synth call. Idle leaves gaps between calls. Working fills them with a moving bass and arpeggio. Airshow splits the call into faster replies. Try the [existing set’s approach](retro-synth.md) of doubling the arpeggio speed while keeping the melody in place.

### Ambient

Let a single texture evolve. Idle introduces a slow swell. Working reveals a soft pulse inside it. Airshow spreads the same sound across a wider register with a quicker shimmer. If the tempos differ, sustain a shared tone through the changes.

### Rock

Build an instrumental suite around a guitar riff. Idle picks out its outline on clean guitar. Working locks the riff to bass and drums. Airshow opens up the chords and adds a high guitar answer. Leave room for the bass to carry the riff when the guitars trade places.

### Electronic

Develop a dance arrangement around a repeating synth figure. Idle lets it drift through a filter. Working adds a steady kick and syncopated bass. Airshow opens the filter and adds a counterline. Make the lift audible even to someone who joins after the build.

## Listening test

1. Loop each track while reading or coding. Check the seam. Does any musical gesture repeatedly draw attention away from the task?
2. In live Plane, use the [desktop defaults](../app/common/settings.gd) of 40% Main and 100% each for Music, Sound effects and Voice. Enable voice for the test. With engine and wind audible, listen for a message or commit cue and a spoken headline during each activity. Repeat during a crossfade. Can you follow every word and recognize the cue without adjusting the sliders?
3. Test Idle ↔ Working, Working ↔ Airshow and Airshow ↔ Idle in both directions. Try all six transitions mid-phrase and again at the biggest harmonic or rhythmic change.
4. Hide the activity label. Can a listener identify the new activity by the end of each fade without hearing a volume jump, a clash or a stumble in the pulse?
5. Play the three tracks in showcase order. Listen for the shared idea, how it changes and where the performance comes to rest.
