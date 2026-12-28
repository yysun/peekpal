# Plane trails show status, labels show events

## Problem

The wing trails in Plane are hard to read as status. They show the last event for about two seconds in one of eight colors. The same line also carries the plane's own color, three stunt colors and gold for the way home. Command orange looks like Claude's orange, and read blue like Codex's blue. Nothing in the trail says "needs you" or "waits for a helper".

Trails are also the only sign on the plane of most events: commands other than the first and third, reads, searches, web lookups, other tools and finished helpers. In recent logs, commands were 60% of Claude's tool calls and 77% of Codex's. Edits, which have a label, were 3% and 5%.

Codex logs when it waits for a helper and when each helper completes. PeekPal ignores both, so its status never says "working with a helper".

## Outcome

The trail answers "how does this turn stand?". Labels and moves answer "what just happened?". Desktop, iPhone and web agree, for both agents.

## Acceptance criteria

- [x] The trail holds one look for as long as the state lasts: the plane's own color while it works, the same color in dashes while it waits for a helper, yellow while a question is open, red for 5 seconds after an error or usage limit. An idle plane leaves none.
- [x] A question outranks a stop, a stop outranks work. An interruption by the user is not a stop. A new turn on the same plane starts without the red of the last.
- [x] No event, stunt or combo changes the trail's color, and the flight home has no gold trail. Stunts and airshows leave the plane's own color when it has no turn. A manual dive on the iPhone keeps its white trails.
- [x] Every successful tool shows a small label above the plane you follow: "command", "edit", "read", "search", "web", "helper" or "tool". The other planes show only "command" and "helper" (asked for by the user after the first version). The same word again counts up in place, for example "command ×4". A failure still shows only "!!!" and the crosswind.
- [x] **Event messages: Off** hides the labels and the "?", and not the trail. A plane whose question outlives its turn stays with its yellow trail. On the web a tool label does not cut short "go!" or the name of a stunt.
- [x] While Codex waits for its helpers, the status line in every view that gets events says "working with a helper" and Plane's trail is dashed. Each helper that completes counts once as a finished helper. A wait that ends without one counts as none.
- [x] A web page that opens or reconnects, or a tab that missed events in the background, shows each plane's state at once, without playing old moves or labels on opening. Limits: a tab from the background still plays the last events, as before, and a wait that began more than 32 events ago can look like work, unless the status line follows that plane.
- [x] No helper name, agent id or message text leaves the reader. The relay format does not change, so older relays, pages and phones keep working.
- [x] The guides explain the trail and the labels, and no longer describe event, combo or gold trails.

## Constraints

Fixed colors, no new setting, no saved state. One set of rules in Godot for desktop and iPhone, and the same rules in the web viewer. The iPhone app is changed but not installed on a phone.

## Non-goals

Labels for thinking, which stays a token count. New sounds or moves. Descriptive tool labels (the step or file name) on the web. Codex commands while they run: Codex logs them only once they finish. Other views keep their event display. An iPhone watching through a relay gets no events, so it shows only work and questions.

Changes [the Plane requirements](../24/req-plane.md) where they color trails by event, and extends [accurate agent status](req-agent-status.md), which left Codex helpers out.

## Later changes

The user asked for these after the acceptance review:

- [x] The loop moves from the third successful command to the end of a turn that took a minute or more, succeeded and left no question open. A plane beside the main one stays until its loop is over.
- [x] A tap or **Space** never picks the barrel roll or the loop, since they mark a command and a finished turn. The airshow keeps all 32 stunts. Each event keeps one fixed move.

The loop adds one value to the relay format, which replaces "the relay format does not change" above. Older relays, pages and phones keep their feed without the loop.
