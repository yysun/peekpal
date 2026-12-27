# A public flight and a private relay

A person away from their Mac wants to check the current workspace from a phone without building the native app or giving the project maintainer access to their activity. The existing demo is under experiments. The private prototype proves that a browser can animate filtered Godot updates. A public URL must keep the owner's pairing and activity private.

## Acceptance

- [x] A maintained viewer and server build outside experiments. GitHub Pages gets a static, clearly labeled sample flight usable under a repository subpath. Watch live opens only a manually entered HTTPS origin. No default private host, credential, activity or relay request on Pages. Cancel returns to the demo.
- [x] Each owner can run one standalone Node.js server with persistent SQLite and WebSocket push. One Mac writes, multiple authorized viewers can read. A fresh connection gets the current flight. Older and competing updates cannot displace an active publisher. Stop clears the feed. A silent publisher goes offline after 15 seconds.
- [x] The server authenticates publishers and browsers separately. Only the owner with server access can issue a single-use five-minute code. Pair on the private origin. A 30-day browser session survives a server restart, can be revoked and cannot publish. Refuse unauthorized reads, writes and cross-origin sockets. No secret in URLs, public output or server logs.
- [x] Desktop Godot sends through its existing reader for both Codex and Claude Code. Preserve workspace and account rules, story and stunt cues, exact-folder pause and native pairing. Explain which visible words can leave the Mac.
- [x] A new owner-private Sites deployment receives and clears isolated updates over WebSocket. Keep the earlier Site and Mac destination unchanged. Document how Sites sign-in differs from Node pairing.

## Scope

Prepare a manual Pages workflow and local commits. Exclude a GitHub push, release, production relay provisioning outside Sites, remote native iPhone changes and central user registration. Keep the experimental copy as a local reference. The formal source is authoritative. Update both root READMEs, CHANGELOG.md and .docs/README.md. Add web/README.md and web/relay/README.md. No dated documents are superseded. No open product decisions.
