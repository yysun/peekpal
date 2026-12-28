# Automatic private Sites setup

> Setup now covers the whole Mac, not one workspace. See [one relay for the whole Mac](req-share-whole-mac.md).

A Mac owner already asking Codex to install the relay should not need to enter its URL, open Settings or forward a request ID. Supersedes the default Copy request workflow in req-approve-relay and req-relay-quickstart. Keep that path available for manual Sites setup. Update root READMEs, web/relay/SITES.md, web/README.md, docs/guide.md, docs/iphone.md, CHANGELOG and the docs index.

- [x] Codex on the same Mac can provision an explicitly selected workspace and a verified owner-only Site, with no manual request exchange. Use the existing separate publishing key and guarded service access. Never expose credentials in arguments, logs, chat or preference files.
- [x] An already running viewer picks up verified access without a restart or open Settings. The same workspace restores access on launch. Respect workspace boundaries and paired phone behavior.
- [x] The owner changed Stop to mean persistent pause. The default Relay panel shows status and Start or Stop for a saved connection. Hide manual address and Forget under Advanced. Stop clears activity and prevents automatic sharing after restart or credential refresh. Only Start resumes. Forget removes credentials, including when stopped, then reveals an empty URL field.
- [x] Failed verification, a stale request and an unapproved change of destination leave the saved connection alone. Repeating setup for the same Site is safe. Explicit replacement is possible.
- [x] Keep Node URL entry and owner approval and the manual Sites fallback. Present only Sites in end-user instructions. Keep self-hosted deployment in technical notes only. Document the single prompt, requirements, token permissions, recovery and verification.

No live account changes, token generation, migration, release or push in this implementation. No open questions.
