# Install PeekPal on a private ChatGPT Site

Open PeekPal and ask Codex on the same Mac. One connection covers every project the window follows. To share one project, close other PeekPal windows and lock this one. Even when nobody is watching, the Mac sends filtered updates to the Site.

> Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this Mac automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

For an existing Site, follow [Upgrading Relay](../README.md#upgrading-relay) to request an update explicitly.

Leave Settings closed. When **Sites live** appears, open the link from Codex and sign in with your ChatGPT account. Connect your paired iPhone over Wi-Fi once so it can watch remotely. Keep the Mac awake and PeekPal running.

**Settings → Relay → Stop** pauses sharing across restarts. **Start** resumes it. **Advanced → Forget** deletes the keys saved on this Mac and opens a blank URL field. Enter a different Site or leave it for Codex. To reuse a forgotten Site, explicitly ask Codex to replace its old publishing key.

## Instructions for Codex

Use the Sites skill and the owner’s connected account. The default flow runs once on the Mac. It needs no request ID, manual URL entry or second publisher. Use the [manual fallback](#manual-fallback) only when requested or given a Settings request.

### 1. Identify the relay and workspace

- For a GitHub install, read this guide from `yysun/peekpal` and use a clean checkout of the requested revision. Record its commit. Keep it separate from the workspace being watched. When the request references an existing URL, match it exactly to the owner’s Site. If a matching dedicated relay is already working, verify and reuse it. Resolve ambiguous ownership or duplicate targets with the owner before changing anything.
- For a new relay, register a dedicated private Worker Site using the Sites workflow. For an existing relay, preserve its project ID, migration history, data and audience. Confirm ownership and owner-only access with no additional users, groups or public link. Stop if the destination is shared or unrelated. Never make activity public.
- When the Site origin is available, use only its canonical HTTPS origin. Confirm the physical workspace path used by the running desktop viewer. The viewer must be PeekPal 5.0.0 or later. If **Settings** has no **Relay** tab, close the window and [run PeekPal again](../../docs/guide.md#from-a-terminal). Use a checkout of the same release for the helper. If the Mac is unavailable, a new private Worker can be installed with publishing disabled until the Mac is ready. Report that distinction.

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

Keep this stage for the connection step. The helper creates or reuses this Mac’s publishing key in Keychain and prints its verifier. For a new writer set the Site secret `PEEKPAL_PUBLISHER_SHA256` to the verifier using Sites. It takes effect on deployment. Reuse a working guard. Replacing a deployed writer disconnects its Mac and requires explicit owner approval. For a service-token refresh on the same Site, try connecting with the current writer before changing any deployment.

If a different relay is saved, stop and confirm the intended switch. Only with owner approval, append `--replace "$previous_origin"` after **both** `prepare` and `connect`, using the exact saved origin. Leave the old connection in place until verification succeeds. A legacy temporary grant must be stopped first.

### 3. Deploy only when needed

1. Use the Sites source workflow for a Worker ES module. Preserve the generated `.openai/hosting.json` project ID. Bind D1 as `"d1": "DB"` and omit `static`.
2. From `web/relay/` copy `build.mjs`, `public/plane.html`, `public/manifest.webmanifest`, the three `public/plane-*.png` icons, `src/schema.mjs`, `src/worker.mjs` and `drizzle/`, preserving paths. Include `public/music/` when referenced by the build. Use the [private viewer build](../README.md#development) if assets are missing. Keep the Mac helpers, local settings, Node server, database and workspace files out of the Site.
3. Run `node build.mjs --push` in the Site checkout. Confirm `dist/server/index.js` and `dist/.openai/hosting.json`. Package and publish privately using Sites, including the D1 migration. Verify the deployed origin, owner-only audience and version. A missing writer verifier blocks writes. Never remove that guard to get a successful connection.

For an explicitly requested viewer update, deploy the requested revision to the same owner-private project with its existing credentials, audience and data. Confirm the signed-in root links the manifest and serves both manifest and icons. [PeekPal Live](../README.md#install-plane) loads that version on the next fresh launch. A public Pages deployment never updates this Site.

Deploy the Worker and live page together with the push build before updating the Mac and iPhone. Reload the web viewer. The Mac sends filtered changes even without viewers and skips periodic uploads. After ten seconds without changes the next read clears stale activity and shows Waiting for updates. All live viewers need an authenticated WebSocket, even with Voice off. The same connection carries optional speech. The viewer makes no separate audio request for speech. The Worker still checks D1 while a viewer is connected. No new database migration, signing key or service token is needed.

### 4. Connect this Mac automatically

Recheck the exact deployed origin, owner and owner-only audience with Sites. The local probes verify the writer guard only. Retrieve the service token privately from the matching Site. Create a missing token only on an explicit request such as the prompt above. Never rotate an existing token without an explicit rotation request. Rotation disconnects all existing clients.

Supply the token and one newline through private stdin to this command. Keep the value out of chat, logs, arguments, environment variables, clipboard and files. Use a non-logging pipe. With an interactive terminal, disable input echo before supplying anything and restore it on exit. If no private channel is available, stop before sending the token.

```sh
/bin/cat | "$godot_bin" --headless --path "$stage/mac" \
  --script "$repo/web/relay/provision-sites.gd" -- "$workspace" "$origin" "$(id -u)" connect
```

The helper uses two empty probes and refuses redirects. It saves verified access to macOS Keychain. Remove the disposable stage on completion or failure. If verification fails, check the origin, guard and token before retrying. Never print either key.

- **Stopped** stays stopped across setup and credential changes. Respect it. Only the owner’s **Start** resumes publishing.
- For an open viewer, verify **Sites live**, a changed sequence after a new event at `/api/flight` and access in the owner’s signed-in browser. Never print activity payloads. If the desktop is closed, report saved access and verify live publishing when it next opens. Distinguish a verified deployment, saved connection and live feed in your report. Give the owner the viewer link.
- The Mac sends the Site-wide viewing token to the paired iPhone over direct Wi-Fi only after confirming the publishing guard. The writer key stays on the Mac. If a phone is lost, have the owner request rotation of the service token, repeat setup and reconnect trusted devices over Wi-Fi. Forgetting local access cannot revoke a token already on a phone.

### Manual fallback

In **Settings → Relay → Advanced**, enter the HTTPS Site origin, choose **Connect**, then send **Copy request** to Codex and keep Settings open. Requests expire after five minutes. Choose **Connect** again for a fresh one.

For this path, verify the same owner, workspace, exact origin and writer as above. Check the request ID is 16 lowercase hexadecimal characters. In the physical workspace with the same history directory, run `/bin/sh "$repo/web/relay/authorize.sh" "$origin" "$request"` with the same private stdin precautions **instead of** the automatic `connect` command. Let the waiting desktop verify and save the connection. Confirm the result as above.
