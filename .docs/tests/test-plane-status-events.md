# Scenarios: Plane trails show status, labels show events

Run headless where no picture is needed, on disposable homes and sample events.

1. **Work.** A turn starts and runs a command, a read and an edit. Expect the plane's own color throughout, and the labels "command", "read" and "edit". Four commands in a row read "command ×4".
2. **Helper.** An agent waits for a helper. Expect dashes in the plane's color and "working with a helper". When the helper completes, the label "helper" shows and the trail is solid again. Same result from a real Codex log and a real Claude log.
3. **Question.** A form opens during a turn and stays open after it. Expect yellow until it is cleared, also with **Event messages** off.
4. **Stop.** An error or usage limit ends a turn. Expect red for 5 seconds, then none. An interruption leaves no red. A turn that starts within those seconds shows its own color.
5. **Idle and play.** An idle plane leaves no trail. A clicked stunt, a ×3 combo, the airshow and the roll that starts the flight home use the plane's own color.
6. **Failure.** A failed tool shows "!!!" and a crosswind, no tool label, and the trail stays in the plane's color.
7. **Event messages off.** No tool labels. The trail still changes.
8. **Web.** Scenarios 1 to 6 with the same cues in the browser viewer. "go!" stays for its full time when a tool finishes under it.
9. **Web page opened late.** Two agents run, and the one the status line does not follow waits for a helper. Expect its trail dashed at once, and no old moves or labels.
10. **Look.** Pictures of every state for both agents, desktop and web: working, helper, question and stop can be told apart.
