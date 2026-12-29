# Adaptive Relay listening checks

HTTPS speech pickup is superseded by binary-relay-voice. The event-only Mac publishing and quiet-state rules still apply.

1. With isolated Node and Sites storage, run an updated Mac without a viewer. Verify filtered changes from both sources, including tool events, then no posts across a former heartbeat. Confirm Stop, clearing, publisher replacement and grants.
2. Advance beyond the old freshness limit. Read as a muted viewer and a voice listener. Check for Waiting without stale content or false disconnection. Verify voice renewal for open listening sockets, expiry after Stop, first new line following long silence with Mac sound on and off, no viewer, cancellation, and fresh follow-up. Check browser and native transitions at the same sequence.
3. Verify the socket scenarios below and preserve existing direct/Wi-Fi, reconnect, call, mute, idle and Stop checks.
4. Confirm existing Site owner and access, protect credentials and data, verify the deployed build using read-only checks. Check the original signed identifier, install over it, verify device metadata. A physical listening and battery comparison is separate from automated tests.

Check the settings boundary with enabled and disabled events and private data before accepting event-only sharing.

## Revised acceptance tests for the final socket decision
Replace the five-second phone HTTP hold checks with a quiet WebSocket trial. Verify zero notification GETs, first and consecutive spoken lines, rolling PCM overlap, in-order cursor pickup, quiet/muted zero audio downloads, calls, denied access and outage. Check actual Godot foreground and background over loopback WSS and HTTPS. Exercise the Worker with a test socket and isolated DB, no PCM in frames. Exercise the browser entry point with and without Voice and failed upgrades. Confirm no HTTP feed after socket failure. Confirm the deployed private Site accepts a socket and returns the expected envelope without accessing private text. Retain the original Mac, grant, settings, Node and delivery checks.

Run socket notification, audio, mute, revocation and denied upgrade checks for both Sites and Node. Keep server endpoint tests for access control and rejection.

Compatibility-only assertions for legacy heartbeat and notification fallbacks are superseded by socket-only delivery. Retain checks for access, Stop, rejection, old display fields and quiet behavior.
