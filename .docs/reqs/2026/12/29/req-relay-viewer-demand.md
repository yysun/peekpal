# Relay viewer demand

The heartbeat policy is superseded by [WebSocket relay listening](req-adaptive-relay-listening.md).

A running Mac currently publishes work even when nobody watches. Reduce idle uploads while keeping muted viewers live.
- [x] On updated Sites and Node relays, start idle and return to content-free five-second heartbeats after the last remote viewer expires. Local Wi-Fi alone cannot wake uploads.
- [x] Authenticated polling phones, browsers and live sockets wake the next heartbeat and receive current activity from both readers even when muted. Internal reads cannot wake uploads.
- [x] Preserve separate voice opt-in, Stop, grants, ordering and older relay interoperability. Wi-Fi stays connection-driven.

No identity tracking, deployment or change to local collection. Changes web/README.md and web/relay/README.md. No whole document superseded or open questions.
