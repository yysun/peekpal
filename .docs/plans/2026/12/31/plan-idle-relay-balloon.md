# Idle Relay balloon

Base 9212afc. A private Godot/Sites probe authenticated both headers, renewed 51 times in 30 minutes and delivered a synthetic ID in 816 ms. Keep the bounded socket with roughly one indexed read per second while sharing, including without viewers. Same lease and ephemeral snapshot, no migration. Upgrade Relay first. Old clients keep the upload header path. Roll back desktop first.

## Phased Tasks
### 1. Deliver only the right request
- [x] In worker.mjs and http.mjs share existing publisher guards with a separate receive-only socket. Bind to run (including Sites slot) and a desktop-generated project generation changed on reset. Preserve pending requests and generation through idle trimming and same-project updates only, never broadcast them. Check expiry and Node revocation. Accept a filtered result by guarded POST conditional on current request without publishing activity or renewing leases.
- [x] In sites.gd advertise generation, connect only after Relay support confirmed, bound retries and renewals, deduplicate, check current reader and cancel on reset, Stop or lost access. Keep old upload negotiation.
### 2. Make waiting flights usable
- [x] Update remote.gd, phone.gd and hosted viewer gesture, run tracking and gift lifetime. Rebuild hosted page. Update guides and changelog.
- [x] Cover the story scenarios with isolated tests and run npm test. No live deployment or physical-device claim.

Expose the new random project generation as the viewer run for upgraded publishers. Keep the internal run for leasing and publisher checks, strip metadata on reads, use the viewer run for Node phone grants and every request including retried GETs. Keep publisher sockets out of viewer broadcasts. Preserve generation and unexpired job in store.mjs expiry too. Reject wrong project even when a stale viewer repeats the original request.
Phone recall uses only the last safe displayed summary in memory on Wi-Fi or Relay. Preserve it through same-run idle only. Clear on disconnect, project change, reset and explicit removal. A fresh connection with no observed summary has nothing to recall.

AR round 2 and independent SA passed after binding viewer retries to the project. Milestone b365d18 passed the isolated Node/Godot disconnect test and Sites fixture checks.

CR found that reusing the project identity for phone authorization could end locked listening. Keep the original lease for Node grant continuity. Reset the locked listener's project cursor on authorized project changes without dropping the stream. Test grant loss separately and include pending requests during dual-publisher takeover.

Milestones ec3b6bf (viewers and docs) and 099a2d6 (review fixes) tested on macOS. CR passed after three rounds. npm test -- --since 9212afc ran 25 files. Two HTTP-only fixtures initially negotiated unsupported sockets, fixed with explicit legacy coverage. On rerun 140 passed, two Windows-only checks skipped, one setup connection failure at auto-sites.test.mjs:208. node --test web/relay/tests/auto-sites.test.mjs passed separately unchanged (one passed, same Windows skip). Cause of that transient failure unconfirmed.
