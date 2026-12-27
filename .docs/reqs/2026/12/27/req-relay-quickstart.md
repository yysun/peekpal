# Deploy a relay and pair a browser

> Default setup and Stop behavior superseded by [automatic private Sites setup](req-auto-sites.md).

Owners currently configure a cloud host manually and need its terminal to pair each browser. Make the first deployment repeatable and let an approved Mac invite a browser without handling server credentials. Supersede the CLI-only pairing instructions in the root READMEs, web and relay guides and docs/guide.md. Update .docs/README.md and the changelog.

- [x] Provider-neutral instructions cover Node, persistent SQLite, HTTPS, owner approval and verification. The owner chose instructions only. No deployment button or template.
- [x] Owner approval remains mandatory. Only a current, approved Node publisher or existing operator CLI can issue a five-minute, single-use browser code. A browser receives read-only access. Keep existing rotation, pairing, session expiry and revocation protections.
- [x] Settings → Relay → Pair browser shows a code on the live Mac for the selected workspace. Fail safely for a changed destination, expired or stale request, old server or disconnected relay. Preserve private Sites and phone behavior.
- [x] A private Sites owner can point Codex to one runbook. The existing Mac request references it. Keep the owner-only guard and the existing approval handoff.
- [x] Test the deployment configuration locally and demonstrate the Settings-to-browser flow, access boundaries and prior approval paths.

No hosted deployment, billing, automatic publisher enrollment, push, release, schema migration, new private Sites route or phone changes. No blocking questions.
