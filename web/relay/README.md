# Technical notes for the self-hosted PeekPal relay

Host one private Plane feed for your Windows PC or Mac. The self-hosted version runs on Node.js 22.13 or newer with built-in SQLite and the `ws` package. Use one server process and a persistent local disk. No Cloudflare account, external database, Godot installation or build tools are needed on the server.

This guide covers the **self-hosted Node server**. For a ChatGPT Site, follow [private Sites deployment](../README.md#private-sites-deployment). Both serve the same [HTML viewer](../README.md), so the public demo is optional.

**Upgrading an existing relay?** [Update the server and live page first](../README.md#upgrading-relay). Keep the same HTTPS origin and persistent disk. Updated viewers need WebSockets for all live activity, even with Voice off.

## Cloud hosting

1. Deploy **one instance** of `web/relay/` as a Node web service. If you use the cloud source archive, extract it and use the folder containing `server.mjs`. Set the build command to `npm ci --ignore-scripts --omit=dev` and the start command to `node server.mjs`. The viewer is included.
2. Assign a dedicated HTTPS address and mount a writable **persistent disk** at `/data`. Forward the original Host, Origin and WebSocket upgrade headers through the HTTPS proxy. Keep the backend port private. Your host must retain the disk across restarts and deployments.
3. Set the following environment variables. Substitute the actual public origin without a trailing slash and your disk path. Use the provider’s assigned `PORT` if available. Otherwise route traffic to port 8787. Leave `PEEKPAL_APPROVE` unset for now.

   ```dotenv
   HOST=0.0.0.0
   PEEKPAL_ORIGIN=https://relay.example.org
   PEEKPAL_DB=/data/peekpal.sqlite
   ```

4. Start the service and open the HTTPS address in a fresh browser. **Pair this browser** confirms the viewer is reachable. Approve the computer before attempting browser pairing.

## Approve the computer on the server

On your computer, open **Settings → Relay → Advanced**, enter that HTTPS origin and choose **Connect**. Keep Settings open. Within five minutes, approve the code shown on your own computer using either method.

- **Cloud dashboard** — For the first computer, choose **Copy code** and set `PEEKPAL_APPROVE` to just that value. Restart on the same disk. Once **Relay live** appears you can remove this setting. A consumed or expired value grants nothing. To load a local `.env`, use `node --env-file=.env server.mjs`.
- **Shell** — Run the displayed command, for example `node server.mjs approve A12B-34CD-56EF`, in the relay directory with the same `PEEKPAL_DB`. For Docker use `docker exec peekpal node server.mjs approve A12B-34CD-56EF` with your actual code.

Windows account protection or macOS Keychain restores access when you reopen PeekPal in any project. If a restart takes too long, request a fresh code. An unknown request can also mean the service and command used different databases. Rate-limit `/api/publisher/request` at the proxy on exposed hosts.

**Recovery.** Replacing a publisher requires shell access. Append `--replace` to the approval command only to authorize a replacement, including after a successful claim that the computer failed to save. The previous key and any unused browser code stop working and the feed clears when the new computer claims approval. The legacy `publisher` command rotates the key immediately.

## Pair a browser

1. Once **Relay live** appears on your computer, choose **Settings → Relay → Advanced → Pair browser**.
2. Open the same HTTPS address in the browser. Enter the displayed browser code there. The approval code from initial desktop setup serves a different purpose.
3. The browser receives a read-only session for 30 days. For another browser, request a fresh code. Each code works once for five minutes. A new code replaces the previous unused one.

An approved computer can invite viewers. Only share codes with people who should see this relay’s activity. Hiding the code on the computer does not revoke it. To revoke all browser sessions and unused codes, run `node server.mjs forget` on the server with the same database. Existing sessions survive publisher changes, so revoke them before changing who should see the feed.

For older servers or terminal use, `node server.mjs pair` still issues a browser code. Never run `publisher` to add a browser. An already paired iPhone learns viewing access on its [next direct Wi-Fi connection](../../docs/iphone.md#watch-away-from-wi-fi). **Forget iPhone** withdraws the phone grant on the next published update.

After pairing, [install PeekPal Live](../README.md#install-plane) from the relay’s HTTPS root. Keep the same origin and persistent disk when deploying a newer relay package. The installed viewer picks up the deployed HTML on its next fresh launch. If the app has a separate browser session, pair it with a new code.

## Try it on the Mac

For a loopback-only trial, run `npm ci --ignore-scripts` and `node server.mjs` from this directory. If using the bundled npm archive, run `node server.mjs` directly in its `package` directory. Visit [the local viewer](http://127.0.0.1:8787) and run `node server.mjs pair` in another terminal in that directory. An idle relay shows **Waiting for computer**.

## Temporary loopback test

Use a Mac running the PeekPal desktop code that supports self-hosting. From the relay directory on that Mac, set the workspace to the folder where you will open PeekPal. Sharing covers every project its window follows. To share one project, close other PeekPal windows and click the padlock at the bottom left. Another authorized window can take over after 15 seconds without an upload.

```sh
relay="$PWD"
workspace="$HOME/Projects/example"
node server.mjs publisher | (cd "$workspace" && /bin/sh "$relay/authorize.sh" http://127.0.0.1:8787)
```

The publisher command creates a new key and invalidates the previous publisher. Pipe it directly to the Mac. Keep it out of URLs, shell arguments and browser code. Only a digest is kept in SQLite. The shell helper uses a private, in-memory Git credential cache for up to 24 hours. Loopback HTTP is for temporary local tests. For remote use follow the approval steps above. Stop an existing remembered connection before using the temporary helper.

Open or reopen PeekPal for that workspace. The grant stays with that folder’s window, including when it follows another project, and can resume when you reopen the folder within 24 hours. Look for **Relay live**. **Settings → Relay → Stop** ends this temporary grant. For a saved connection, **Stop** pauses across restarts until **Start**. Use **Advanced → Forget** to remove it and enter a replacement URL. A forgotten publisher needs fresh approval with `--replace` if the server still has its old key. The computer uses one destination at a time, for whichever project the window shows. This is separate from native iPhone pairing.

## Reach the relay from a phone

Give the relay a dedicated HTTPS origin. Put a TLS reverse proxy in front of it and forward the original Host, Origin and WebSocket upgrade headers. Bind the backend to loopback or a protected container network. Use a timeout longer than the relay’s 10-second WebSocket ping interval. The public origin must match the browser address exactly, without a path or trailing slash.

For example, on a remote server with a local proxy, run these commands from the installed relay directory.

```sh
export PEEKPAL_ORIGIN=https://relay.example.org
export PEEKPAL_DB=/srv/peekpal/data/peekpal.sqlite
node server.mjs
```

An example Caddy configuration follows.

```caddyfile
relay.example.org {
    reverse_proxy 127.0.0.1:8787
}
```

[Approve the computer](#approve-the-computer-on-the-server), then pair each browser on the private viewer. Connect the native iPhone directly over Wi-Fi after setup or key rotation. It will [switch to the relay automatically](../../docs/iphone.md#watch-away-from-wi-fi).

The default database is `data/peekpal.sqlite` relative to the working directory. Set `PEEKPAL_DB` consistently for the server and CLI if you change it. `HOST` and `PORT` default to `127.0.0.1` and `8787`. Only the local loopback setup accepts plain HTTP from Godot.

### Docker from the repository

```sh
docker build -t peekpal-relay .
docker run -d --name peekpal -p 127.0.0.1:8787:8787 \
  -v peekpal-data:/data -e PEEKPAL_ORIGIN=https://relay.example.org peekpal-relay
```

Use the Docker approval command and a reverse proxy as above. Do not expose the internal HTTP port publicly.

## Data and lifecycle

With the updated desktop and relay, sharing sends filtered changes even when nobody is watching. The computer sends no periodic heartbeat. While sharing, the desktop opens an authenticated WebSocket at `/api/publisher` to receive Git request IDs. Relay checks for requests about once a second even without viewers. The desktop posts the filtered reply separately to `/api/flight`. Only the requesting viewer can retrieve it, once within 12 seconds. Settings still control event messages. Counters and animation cues work as before. Stop sharing on the computer to end uploads.

Only a listener requesting voice grants up to 12 seconds of speech demand. After a quiet spell, the computer checks for a listener when it sends the next eligible headline. Update the relay before the computer and viewers.

Godot posts filtered snapshots to `/api/flight` using a publisher bearer key. Browsers and paired iPhones receive the current snapshot and subsequent changes over a WebSocket at `/api/stream`. If the network blocks the upgrade, the clients retry the socket. No live updates arrive until it connects.

Paired browsers load music from `/music/0` through `/music/20` on demand. The viewer checks each cached MP3 against the SHA-256 hash in the current HTML build. Deploy the HTML and music files from the same build. Revoking access blocks new downloads. Previously cached music stays on the device until site data is cleared or the browser evicts it.

With Voice enabled, updated viewers request `voice=2` on the authenticated activity socket. Each binary message starts with a four-byte little-endian JSON header length, the UTF-8 event header (including line ID, first chunk index and end flag), then up to 120,000 bytes of mono signed 16-bit little-endian PCM at 24 kHz. Each socket tracks its own position. Clients skip overlap on renewal and drop incomplete lines after gaps. Activity without speech stays in text frames. Older viewers can still use the previous notice route. Up to five half-second audio chunks fit in the current SQLite snapshot. Muting closes the voice subscription and reconnects without audio. Listening permission expires within 12 seconds of the last renewal.

A paired native iPhone gets separate read-only access when sharing is enabled. The computer sends the phone key only to the paired phone, and its digest with authenticated updates to Node. The relay returns activity only for a matching live snapshot. Update and restart Node to let phones request live voice with the same read grant. Like browsers, they can renew a 12-second listening lease. Short clips pass through SQLite. Phones can keep listening when locked. After ten seconds without an update, an authorized phone receives a run and sequence with an empty snapshot. It shows **Waiting for updates** and keeps listening. Clearing the feed removes the grant. Replacing the publisher invalidates the grant. Restarting the relay discards this grant until the computer updates it. **Forget iPhone** or stopping iPhone sharing on the computer revokes access on the next update. The CLI `forget` command clears browser sessions and pending pairing codes.

SQLite holds one snapshot, which may include agent replies, current topic names, temporary task numbers and the latest 32 animation cues. Restrict filesystem and backup access accordingly. The API hides event-only activity after ten seconds. Cleanup strips private activity and sound after 15 seconds even without a read. Only the run, sequence, timing and speech demand can remain. Stopping sharing requests immediate deletion. The relay stores no activity timeline. Anyone with server shell access can issue keys and viewer codes.

Run `npm test` here for the server suite. The repository also exercises the computer viewer with isolated Codex and Claude Code fixtures on macOS. To rebuild `public/plane.html`, run `npm ci` and `npm run build:live` in the sibling `web/viewer/` package with Godot and FFmpeg installed. Run `npm pack` in `web/relay/` after installing dependencies to make a standalone archive.
