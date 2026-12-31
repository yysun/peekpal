# iPhone computer controls
Make a phone shared between home and work computers predictable. Resolve the five issues in the Windows pairing scenario analysis.

- [ ] Automatic tries the last success, other nearby saved computers, then Relay. Recover from stale addresses, quiet or pending Relay and late discovery. Preserve healthy direct connections and manual selection across restart.
- [ ] When iOS reports Wi-Fi unavailable, bypass local attempts and the initial Relay wait for the chosen computer, including during locked listening. Respect Disconnect, keep backoff on relay failure, never borrow another computer's Relay, and resume foreground discovery when Wi-Fi returns. Unknown status uses normal ordering.
- [ ] Forgetting a manually chosen offline computer returns to Automatic with the last successful surviving computer first.
- [ ] On iPhone, Connect and Pair another let the user choose a nearby computer before a pairing attempt. Handle disappearance, code mismatch, cancellation, and changing discovery order. Never trust the advertisement for authentication.
- [ ] Disconnect can pause a search. Stop retries and pending connections until explicit reconnect, another user selection or relaunch. Keep saved pairings.
- [ ] Set, edit and clear local nicknames per saved computer. Keep stable identification, survive restart and preserve other computers when forgetting one.

Retain existing v1 pairings, code comparison, scoped credentials, one foreground feed, locked listening for the chosen source, reader, privacy and account checks. No new dependencies or desktop protocol, no distribution changes. Update README.md, README.zh-CN.md, docs/iphone.md, docs/guide.md and CHANGELOG.md. Extends windows-iphone-hosts, supersedes no whole record. No blocking questions.
