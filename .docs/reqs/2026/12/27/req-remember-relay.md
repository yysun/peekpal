# Remember remote viewing

> The relay is no longer tied to a workspace. See [one relay for the whole Mac](req-share-whole-mac.md).

> Default setup and Stop behavior superseded by [automatic private Sites setup](req-auto-sites.md).

> Manual Mac credential entry superseded by [approve-relay](req-approve-relay.md).

An owner leaving Wi-Fi should be able to keep watching after restarting PeekPal. Today the Mac forgets its publisher authorization after a reboot or 24 hours. A private Site requires ChatGPT sign-in. A self-hosted relay can accept a separate read-only phone grant.

- [x] Mac Settings can set or replace a validated HTTPS origin and matching credential for the current workspace. Restore an explicitly remembered connection on launch without the 24-hour cap. Never reuse a key across origins. Stop removes saved access. Preserve temporary sessions and existing privacy and workspace boundaries.
- [x] A paired compatible iPhone learns its private relay over the authenticated direct connection, remembers it with that pairing and forgets it with the Mac. Old phones retain direct access. No publishing credential reaches any viewer.
- [x] Prefer local Wi-Fi. When unreachable, offer Open relay for private Sites using the system browser. For self-hosted Node relays, automatically show both sources’ current activity and headlines in Plane, return to direct viewing when it reconnects and respect manual disconnect, suspension and revocation.
- [x] Watch live remembers a validated HTTPS origin locally, supports changing and forgetting it, works with unavailable storage and saves no credentials. Keep the public demo separate from private reads.
- [x] Verify the current workspace can restore the existing private Site connection without its temporary cache. Keep the Site private. No automatic launch at login, new Site, remote native voice or release. No change to phone pairing file format.

Update README.md, README.zh-CN.md, CHANGELOG.md, docs/iphone.md, docs/guide.md, web/README.md, web/relay/README.md and .docs/README.md. Earlier dated stories describe the initial relay. No living document is retired.
