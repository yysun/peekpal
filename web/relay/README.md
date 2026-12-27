# PeekPal Relay

Host one private Plane feed for your Mac. The self-hosted version runs on Node.js 22.13 or newer with built-in SQLite and the `ws` package. Use one server process and a persistent local disk. No Cloudflare account, external database, Godot installation or build tools are needed on the server.

## Try it on the Mac

From this directory in the repository, run `npm ci --ignore-scripts` and then `node server.mjs`. If you unpacked the release archive, enter its `package` directory and run `node server.mjs` directly. The archive includes the viewer and its runtime dependency.

Open [the local viewer](http://127.0.0.1:8787). In another terminal in the same directory, run the following and type the returned code into the viewer.

```sh
node server.mjs pair
```

The code is valid once for five minutes. Generating a new code replaces the previous unused code. Each paired browser gets a 30-day, read-only session. Use `node server.mjs forget` to revoke all browsers and pending codes. An idle relay shows **Waiting for Mac**.

## Connect the desktop viewer

Use a Mac running the PeekPal desktop code that supports self-hosting. From the relay directory on that Mac, set the workspace to the exact folder you want to share.

```sh
relay="$PWD"
workspace="$HOME/Projects/example"
node server.mjs publisher | (cd "$workspace" && /bin/sh "$relay/authorize.sh" http://127.0.0.1:8787)
```

The publisher command creates a new key and invalidates the previous publisher. Pipe it directly to the Mac. Keep it out of URLs, shell arguments and browser code. Only a digest is kept in SQLite. The shell helper uses a private, in-memory Git credential cache for up to 24 hours. Loopback HTTP is for temporary local tests. For remote access use HTTPS and **Settings → Relay → Save and connect** on the Mac to persist a publisher key in Keychain. Stop an existing remembered connection before using the temporary helper.

Open or reopen PeekPal for that workspace. Look for **Relay live**. Use **Settings → Stop Relay sharing** before switching servers. A workspace uses one destination at a time. Switching folders pauses sharing. Returning resumes it. This is separate from native iPhone pairing.

## Reach the relay from a phone

Give the relay a dedicated HTTPS origin. Put a TLS reverse proxy in front of it and forward the original Host, Origin and WebSocket upgrade headers. Bind the backend to loopback or a protected container network. Use a timeout longer than the 10-second heartbeat. The public origin must match the browser address exactly, without a path or trailing slash.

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

From the workspace on the Mac, use the same database for both admin commands. Replace the SSH host and paths with your own. Enter the output of the second command at your relay URL in the phone browser.

```sh
ssh myserver 'cd /srv/peekpal && node server.mjs publisher' | /bin/sh /path/to/relay/authorize.sh https://relay.example.org
ssh myserver 'cd /srv/peekpal && node server.mjs pair'
```

The default database is `data/peekpal.sqlite` relative to the working directory. Set `PEEKPAL_DB` consistently for the server and CLI if you change it. `HOST` and `PORT` default to `127.0.0.1` and `8787`. Only the local loopback setup accepts plain HTTP from Godot.

### Docker from the repository

```sh
docker build -t peekpal-relay .
docker run -d --name peekpal -p 127.0.0.1:8787:8787 \
  -v peekpal-data:/data -e PEEKPAL_ORIGIN=https://relay.example.org peekpal-relay
docker exec peekpal node server.mjs pair
```

Run `docker exec peekpal node server.mjs publisher` through the same private pipe to the Mac. Use a reverse proxy as above. Do not expose the internal HTTP port publicly.

## Data and lifecycle

Godot posts filtered snapshots to `/api/flight` using a publisher bearer key. Browsers receive the current snapshot on `/api/stream` and subsequent changes over a same-origin WebSocket. If the network blocks the upgrade, the browser falls back to authenticated HTTP reads and periodically retries. Slow clients reconnect to the latest state.

A paired native iPhone gets separate read-only access when sharing is enabled. The Mac sends the phone key only to the paired phone, and its digest with authenticated updates to Node. The running relay accepts the phone key only for a matching live snapshot. Restarting the relay discards this grant until the Mac updates it. **Forget iPhone** or stopping iPhone sharing on the Mac revokes access on the next update. The CLI `forget` command clears browser sessions and pending pairing codes.

SQLite holds one snapshot, which may include agent replies, current topic names, temporary task numbers and the latest 32 animation cues. Restrict filesystem and backup access accordingly. The API expires the snapshot after 15 seconds of silence. The running server deletes expired activity on its next cleanup tick and also checks on startup. Stopping sharing requests immediate deletion. The relay stores no activity timeline. Anyone with server shell access can issue keys and viewer codes.

Run `npm test` here for the server suite. The repository also exercises the Mac viewer with isolated Codex and Claude Code fixtures on macOS. To rebuild `public/plane.html`, run `npm ci` and `npm run build:live` in the sibling `web/viewer/` package with Godot and FFmpeg installed. Run `npm pack` in `web/relay/` after installing dependencies to make a standalone archive.
