# Approve a relay once

> Default setup and Stop behavior superseded by [automatic private Sites setup](req-auto-sites.md).

A Mac owner adding a relay currently handles a permanent publishing secret. The server owner needs to authorize this workspace without exposing that secret to anyone copying a command. Replace the manual entry part of req-remember-relay and plan-remember-relay. Keep their reconnect, stop and phone guarantees. Update both root READMEs, web and relay guides, iPhone rotation instructions, docs/guide.md and the docs index.

- [x] Settings accepts just a trusted HTTPS origin. A fresh Node relay accepts publishing after operator approval by one command from the Mac screen against that relay's database. No key entry.
- [x] A cloud owner without shell access can approve the first Mac by setting the server-generated request code through .env or the hosting dashboard and restarting against the same disk. Expired and reused settings grant nothing. Environment configuration cannot replace a publisher. CLI replacement stays explicit.
- [x] An owner-only Site offers one-time Codex setup on the Mac, with separate publisher protection. Existing authorized connections require no setup again.
- [x] Expired, invalid, cancelled and wrong-workspace requests cannot change the Mac's saved connection. A pending request sends no activity. Replacing a Node publisher requires explicit owner intent.
- [x] Approved connections use existing workspace Keychain restore and Stop. Keep existing browser pairing and paired phone fallback for both readers. Explain approval, expiry and recovery.

No migration, public relay, browser administration, native app changes, Site redeployment or release. No blocking questions.
