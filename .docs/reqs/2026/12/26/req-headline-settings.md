# Headline and voice settings, regrouped

> The choice now applies to every project. See [one headline source for the whole Mac](../27/req-share-whole-mac.md).

Asked for on 26 December 2026: the **V** key, headline and speech options "can be better organized". The user chose the regrouping below over adding a model menu or only adding feedback for **V**.

## Problem

- **Read headlines** decides what happens to headlines, but sits on the Voice page among the sound options.
- Voice is crowded and Headlines nearly empty.
- Voice mixes a switch for one project with options for all projects, so a long footnote explains it.
- **V** shows nothing when pressed, while **M** does.
- "Voice" names both a page and a row on it.

These come from reading the screen and its code, not from reports by several users.

## Outcome

Headlines says what the user gets, Voice how it sounds.

## Acceptance

- [x] Headlines comes directly above Voice in the list of pages.
- [x] Headlines shows who writes the headlines, the Ollama model or the agents, as text only.
- [x] **Language** is on Headlines. With No Ollama it is disabled and still shows the saved choice.
- [x] **Read aloud** is on Headlines, says that it holds for this project and names **V**. The switch and **V** always agree.
- [x] Voice has **Engine**, **English**, **Mandarin**, **Volume** and **Play on**, and all of them hold for all projects.
- [x] Pressing **V** briefly shows whether reading is now on or off.
- [x] Where nothing can read aloud, the Read aloud row and the Voice page are both hidden, and **V** shows nothing.
- [x] Every page fits the panel. Saved settings keep their names and format.

## Non-goals

- Choosing the Ollama model in settings. [The settings requirements](../25/req-settings.md) keep that menu outside.
- New voices, keys or saved values.

## Documents

Changes the rules of [Spoken headlines](../../../../../docs/guide.md#spoken-headlines) and [Settings](../../../../../docs/guide.md#settings), both READMEs and the changelog. Supersedes no earlier requirement.
