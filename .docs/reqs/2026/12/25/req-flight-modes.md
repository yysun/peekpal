# One table for how Plane flies

> On the iPhone, the one-lap rule is superseded by [phone autopilot](../28/req-phone-autopilot.md): 30 seconds at home.

Asked for on 25 December 2026. Flying home first felt like idling. The user wanted it "like the working mode, bigger turns and engine sounds", then pointed out that speed, engine sound, propeller, turns and music should be one fixed set for idle, work and stunt, "not to set one by one".

## Problem

Speed, engine, propeller and music each worked out for themselves whether the planes were at work. Flying home was missing from all of them, so with no agent working it slowed to idle speed near the city, with a quiet engine and idle music. Fixing that one by one needed a special case in three places.

## Outcome

The view is in one of three modes, and everything follows it. Flying home is work.

## Acceptance

- [x] Speed, engine, propeller and music for idle, work and the stunt show stand in one table. One place decides the mode. Turns follow from the speed.
- [x] While a turn runs, or while the planes fly home, the mode is work. During the stunt show it is show. Otherwise it is idle.
- [x] With no agent working, flying home and circling has the speed, engine, propeller and music of work. The planes lean clearly into the circle, without flying on their side.
- [x] The flight home ends by itself after one lap around the city. Then the planes fly on, and everything returns to idle if no agent works. Asked for on 25 December 2026, after a first version circled until told to leave.
- [x] Stunts start and end smoothly, also when the mode changes in the middle of one. Asked for during the work.
- [x] Mac and iPhone behave the same, for Codex and Claude Code.
- [x] Idle and working flight on the way between countries keep their speed, sound and music.

## Constraints

- Changes ease in. The plane never jumps.
- A single stunt after a click or tap keeps the mode it starts in. Its engine burst stays. Switching the score for two seconds would be worse.
- A plane still hurries to a storm cloud or balloon that is ahead when work ends.
- Around the city the speed has an upper limit, or the planes would circle on their side.

## Non-goals

- Settings for users to change these numbers.
- Modes in Voyage, Kart and Living Type.

## Documents

- Rules that change: [Skill](../../../../../docs/skill.md) (Switch views, Fly home), [iPhone](../../../../../docs/iphone.md) (Fly home).
- Superseded: none.
