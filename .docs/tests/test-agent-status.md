# Scenarios: accurate agent status

Run through the real reader on disposable homes, headless.

1. **Helper outlives the reply.** Claude starts a background helper and ends its reply. Expect no end; the helper shows as running. The helper reports, Claude answers: one end, helper counted once.
2. **Two helpers.** The first reports and Claude comments. Expect the turn to stay open for the second.
3. **Failure, resume, stop.** A failed helper shows as failed. A resumed one holds the turn again. A stopped one that Claude never answers ends the turn.
4. **You move on.** A new message or interruption while a helper runs ends the turn at once. The next turn ends its reply while that helper still runs: it stays open too.
   A report that arrives just before the final answer gives one end, after Claude answers it. A pickup of something else does not count as reading it.
   After 15 quiet minutes, a new prompt forgets a helper that never reported.
5. **Opened late.** PeekPal starts while Claude rests and a helper runs. Expect "working with a helper". The same for a phone that reconnects.
6. **Question.** A Claude form reads "waiting for you" until answered. Codex keeps "working" beside its question, and reads "waiting for you" after its turn.
7. **Limit.** A usage limit reads "hit its usage limit", another API error "stopped early". Neither error text is shown. A helper that reports after the limit opens no turn.
8. **Older parts.** A relay without the new header, and a page asking for `activity=1`, only see old words and stay connected.
