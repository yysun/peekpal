# A settings screen

> Idle flight no longer uses the home city, superseded by [Fly home and free flight](../28/req-phone-autopilot.md).

Like most games, PeekPal should have one screen where the user sees and changes how it behaves: home, controls, sound and messages. Asked for on 25 December 2026, together with graphics, which the user dropped the same day.

## Problem

PeekPal's options are hard to find, and most are forgotten when the window closes.

| Option | Today | What goes wrong |
|---|---|---|
| Home | Device location, else the time zone's main city | The city can be wrong in a large time zone, and it cannot be changed. The only way to avoid the location request is to refuse it. |
| Controls | Keys are described only in the docs. Seven or more work in Plane, fewer in the other views. | Nothing in the window says that they exist. |
| Sound | **M**, **−** and **+** in Plane, for music and engine together | The volume returns to 40% in each new window. The music cannot be turned down without the engine. |
| Messages | `PEEKPAL_SHOW_MESSAGES`, set before launch | It must be known in advance and needs a restart. |

These are gaps found in the code, not reports from several users. Only the request itself shows demand.

## Outcome

The user opens settings from any view, changes something, sees or hears it at once, and finds it the same in the next window. Someone who never opens the screen notices no change except the way in.

## Acceptance

### The screen

- [x] A visible button opens settings in all four views. **Escape** opens them too while live. During a replay, **Escape** still returns to live.
- [x] **Escape** or a close button closes the screen. It works by mouse alone and by keyboard alone, and the focused item is always visible.
- [x] While it is open, keys and clicks do not reach the view: no stunts, camera moves or replay. The view, the sessions and the headlines go on behind it.
- [x] It fits, without text cut off, in the smallest window in which the current bottom controls fit.
- [x] Each change applies at once, without a restart or a Save button. **Reset to defaults** restores every setting after one confirmation.

### Home

- [x] The user chooses **Automatic** (as today), **Time zone** (never requests a location) or **a city** picked from a list that works offline. A search and a region filter narrow it together.
- [x] **H** and idle flight both use that choice, and the marker names a picked city.
- [x] The screen says which home is in use now, such as "Toronto, from your time zone". Opening the screen never requests a location by itself.
- [x] A location read from the device is still never saved. Only the choice, and the name of a picked city, are.

### Controls

- [x] The screen lists the keys and mouse actions of the current view and of replay, and only those that work there.

### Sound

- [x] Three volumes from 0 to 100%: **Main**, **Music** and **Sound effects**. Main scales the other two. Sound effects are the engine and the wind, the only ones today.
- [x] Music at 0% leaves the effects as they were, and the other way round.
- [x] A mute switch silences everything and keeps all three volumes. (Superseded in part by [the voice server](req-voice-server.md): the voice came later and has its own switch and volume.) The switch and Main always agree with **M**, **−** and **+**, whichever was used last. The keys leave Music and Sound effects alone.
- [x] All three volumes and mute carry over to the next window. The first start sounds as today: Main at 40%, the other two at 100%.

### Messages

- [x] **Your messages** can be on (your words), cue (only "go!") or off (neither). On is the default, now in Voyage too. Kart has no room for words and shows "go!" for on. Living Type has no "go!" and keeps its headline.
- [x] **Tool labels**, such as "Run the tests" or a file name, can be on or off. Off is the default.
- [x] **Event messages**, such as "edit", "command failed" and "3 files +40 −12", can be on or off. On is the default. Off hides only the words: trails, clouds, cubes, stars and balloons stay.
- [x] Each one works alone, while PeekPal runs, in live view and in replay. Turning one off removes what is on screen at once, also a message that is Living Type's headline.
- [x] With your messages not on, or tool labels off, their text does not leave the log reader, as before.
- [x] `PEEKPAL_SHOW_MESSAGES`, when set, still wins for that window over your messages and tool labels: 0 means cue without labels, 1 means both on. The screen says so.
- [x] The screen says that agents' headlines still show.

### Saving

- [x] Settings hold for the user on this computer, across all projects. The view and the Ollama model stay remembered per project, in their own menus.
- [x] Missing, damaged or unknown saved values fall back to the defaults, one by one, without an error on screen. If saving fails, the setting still works in this window and the screen says that it was not saved.
- [x] Tests, demos and recordings do not read or change the user's settings.

## Constraints

- Saved settings are private to the user, under the same protection and folder (`PEEKPAL_HOME`) as other saved choices.
- No network access, and no new dependency.
- The saved format is hard to change once released. It holds only what the user chose, never computed values such as the resolved time zone city.
- The same behavior on macOS and Windows x64. What was not run on Windows is reported as unverified.

## Non-goals

- Changing keys.
- New sounds, or separate volumes for engine and wind.
- Graphics options, such as full screen, quality, shadows or frame rate.
- Sound in views other than Plane, settings per project, syncing, languages, or moving the view and model menus here.
- The 90-second idle delay, plane speed and other tuning.

## Decisions

- **Controls lists the keys and does not change them.** The user's choice on 25 December 2026. Changing them can follow once someone needs a different key.
- **A picked city is saved, the device's location never is.** Proposed to the user the same day, without an objection. The docs promise that PeekPal never saves the location, so their wording changes to say this.
- **Main, Music and Sound effects have their own volumes.** Asked for by the user the same day, in place of the single volume first proposed.
- **Three separate controls for messages.** Chosen by the user the same day, in place of one setting with three steps. Agents' headlines get no switch for now.
- **No Graphics page.** Dropped by the user the same day: the default is good already. Nobody has reported PeekPal being slow, and Plane holds 30 frames a second on an M5. Its load on the graphics chip was not measured. Look again if it drains a battery, runs hot or stutters, and try a lighter default for everyone before a setting.

## Documents

- Rules that change: [Skill](../../../../../docs/skill.md) (Switch views, Fly home, Idle flight, Your messages on screen), [README](../../../../../README.md), [简体中文](../../../../../README.zh-CN.md) and `skills/peekpal/SKILL.md`.
- Superseded: no earlier requirement as a whole.
