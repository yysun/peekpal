# Spoken headlines: sooner, whole and in step

Asked for on 28 December 2026: the voice "is delayed too much", headlines and voices should go together, and "make sure all headlines show, even no voice".

## Problem

- Ollama unloads its model after a minute without a headline. That day 133 of 440 requests took 5 s or more.
- Qwen loads at the first headline of a window. Following a turn to another project opens a new window, so it can load again: 3.3 to 5.7 s to the first 0.7 s of sound instead of 0.3 to 0.5 s.
- Plane can show the next headline after about 3 s, while reading one takes 5 to 12 s. The next headline cuts the voice off.
- A project switch drops headlines that wait or are still being written.

## Acceptance

- [x] Ollama is asked to keep its model for 10 minutes after each headline.
- [x] With **Play on this Mac** on and Qwen as the engine in use, opening a window loads Qwen without a headline. Otherwise opening a window starts no voice server.
- [x] A project switch keeps the loaded Qwen server.
- [x] A headline shows without waiting for its voice, and the voice is requested at that moment.
- [x] While this Mac reads a headline, the next one waits until the voice ends.
- [x] Every headline shows, in order and long enough to read, with voice on or off. When several wait, only the newest is read aloud. Questions are always read.
- [x] A waiting headline that is a question ends the hold. A question being read is not cut off by another one.
- [x] A voice that gives no sound does not hold headlines up for long.
- [x] With voice off on this Mac, headlines and the voice for phones and browsers follow the same order and pace as before.
- [x] An automatic project switch lets headlines that wait, are being written or are being read finish first, for at most 30 s.

## Constraints and non-goals

- No new setting, saved value or change to the relay, phone or server protocol.
- Phones and browsers do not hold the Mac's headlines.
- Kokoro still loads at its first line.
- A question counts when the headline on screen ends with it. One cut off at 300 letters does not.

## Documents

Changes [Spoken headlines](../../../../../docs/guide.md#spoken-headlines), [Local headlines](../../../../../docs/guide.md#local-headlines) and [Follow projects](../../../../../docs/guide.md#follow-projects). Supersedes the rule that each line interrupts the one before it on this Mac.
