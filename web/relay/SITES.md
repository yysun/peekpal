# Install PeekPal on a private ChatGPT Site

Ask Codex on the Mac that runs PeekPal:

> Install the PeekPal server on my private ChatGPT Site from GitHub `yysun/peekpal`. Follow `web/relay/SITES.md`.

Use the [normal Mac desktop launcher](../../README.md#quick-start) in the workspace you want to share. If **Relay** is missing, check the [version note](../../README.md#watch-away-from-your-mac). When Codex gives you the Site address, enter it in **Settings → Relay**, choose **Connect**, then **Copy request** and send that request to Codex. Keep Settings open. It contains the address and a five-minute request ID. You never need to paste a key or service token. If **Sites live** already appears for this Site, you are done.

## Instructions for Codex

Use the Sites skill and the owner’s connected account. This target runs the private viewer and Worker with D1. For a self-hosted Node deployment use the [separate server guide](README.md).

### 1. Identify the relay and workspace

- For a GitHub install, read this guide from `yysun/peekpal` and use a clean checkout of the requested revision. Record its commit. Keep it separate from the workspace being watched. When the request references an existing URL, match it exactly to the owner’s Site. If a matching dedicated relay is already working, verify and reuse it. Resolve ambiguous ownership or duplicate targets with the owner before changing anything.
- For a new relay, register a dedicated private Worker Site using the Sites workflow. For an existing relay, preserve its project ID, migration history, data and audience. Confirm ownership and owner-only access with no additional users, groups or public link. Stop if the destination is shared or unrelated. Never make activity public.
- When the Site origin is available, use only its canonical HTTPS origin. Confirm the physical workspace path used by the running desktop viewer. If the Mac is unavailable, a new private Worker can be installed with publishing disabled until the Mac is ready. Report that distinction.

### 2. Prepare the Mac writer

Run on the owner’s Mac with a staged copy of PeekPal and the same history directory as the viewer. Set `PEEKPAL_HOME` if it differs from `~/.peekpal`. Substitute the actual checkout, workspace and verified Site origin. The two folders can differ.

```sh
repo="$(cd /path/to/peekpal && pwd -P)"
workspace="$(cd /path/to/watched/workspace && pwd -P)"
origin=https://your-site.your-account.chatgpt.site
stage="$(mktemp -d)"
cp -R "$repo/app" "$stage/mac"
godot_bin="$(cd "$repo" && node --input-type=module -e 'import {godot} from "./app/scripts/runtime.mjs"; console.log(godot())')"
"$godot_bin" --headless --path "$stage/mac" --import
"$godot_bin" --headless --path "$stage/mac" \
  --script "$repo/web/relay/provision-sites.gd" -- "$workspace" "$origin" "$(id -u)" prepare
```

The helper creates or reuses the publishing key in the Mac’s Keychain and prints only its verifier. Remove the disposable stage after use. For a new writer set the Site secret `PEEKPAL_PUBLISHER_SHA256` to the verifier using Sites. It takes effect on deployment. Reuse a working guard. Replacing another writer disconnects its Mac and requires explicit owner intent. For an existing installation that only needs a service-token refresh, try the handoff first.

### 3. Deploy only when needed

1. Use the Sites source workflow for a Worker ES module. Preserve the generated `.openai/hosting.json` project ID. Bind D1 as `"d1": "DB"` and omit `static`.
2. From `web/relay/` copy `build.mjs`, `public/plane.html`, `src/schema.mjs`, `src/worker.mjs` and `drizzle/`, preserving paths. Include `public/music/` when referenced by the build. Use the [private viewer build](../README.md#development) if assets are missing. Keep the Mac helpers, local settings, Node server, database and workspace files out of the Site.
3. Run `node build.mjs --push` in the Site checkout. Confirm `dist/server/index.js` and `dist/.openai/hosting.json`. Package and publish privately using Sites, including the D1 migration. Verify the deployed origin, owner-only audience and version. A missing writer verifier blocks writes. Never remove that guard to get a successful connection.

### 4. Connect and verify

1. Give the owner the verified URL and request the **Copy request** text from the intended workspace. If it expired, have them choose **Connect** again. Check the origin and 16-character lowercase hexadecimal request ID. Browser pairing codes are for Node only.
2. Retrieve the Site service token through the owner’s Sites connection. If no token is available, ask the owner to explicitly request creation. The Sites tool requires an explicit request to create or rotate a token. Rotation disconnects existing clients. In the physical workspace, run `/bin/sh "$repo/web/relay/authorize.sh" "$origin" "$request"` with the token and a newline supplied through **private stdin**. Use the same `PEEKPAL_HOME` as above. Keep the token out of chat, logs, command arguments, environment variables, clipboard and files. If secure handoff is unavailable, stop before sending any secret.
3. The Mac checks the destination and deployed writer guard before saving access in Keychain. Verify **Sites live**, an advancing heartbeat at `/api/flight` and access from the owner’s signed-in browser. Never print activity payloads. If only the server was verified, say so. Report the Site URL and anything still needed.
4. Connect an already paired iPhone directly over Wi-Fi once. The phone receives the Site-wide viewing token only when the separate writer guard is active. Rotate the service token if a phone is lost, repeat the handoff and reconnect trusted devices. The publishing key stays on the Mac.
