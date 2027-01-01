# Install PeekPal on a private ChatGPT Site

Open PeekPal and ask Codex on the same Windows PC or Mac. One connection covers every project the window follows. To share one project, close other PeekPal windows and lock this one. Even when nobody is watching, the computer sends filtered updates to the Site.

> Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this computer automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

For an existing Site, follow [Upgrading Relay](../README.md#upgrading-relay) to request an update explicitly.

Leave Settings closed. When **Sites live** appears, open the link from Codex and sign in with your ChatGPT account. Connect your paired iPhone over Wi-Fi once so it can watch remotely. Keep the computer awake and PeekPal running.

**Settings → Relay → Stop** pauses sharing across restarts. **Start** resumes it. **Advanced → Forget** deletes the keys saved on this computer and opens a blank URL field. Enter a different Site or leave it for Codex. To reuse a forgotten Site, explicitly ask Codex to replace its old publishing key.

## Instructions for Codex

Use the Sites skill and the owner’s connected account. The default flow runs once on the computer. It needs no request ID, manual URL entry or second publisher. Use the [manual fallback](#manual-fallback) only when requested or given a Settings request.

### 1. Identify the relay and workspace

- For a GitHub install, read this guide from `yysun/peekpal` and use a clean checkout of the requested revision. Record its commit. Keep it separate from the workspace being watched. When the request references an existing URL, match it exactly to the owner’s Site. If a matching dedicated relay is already working, verify and reuse it. Resolve ambiguous ownership or duplicate targets with the owner before changing anything.
- For a new relay, register a dedicated private Worker Site using the Sites workflow. For an existing relay, preserve its project ID, migration history, data and audience. Confirm ownership and owner-only access with no additional users, groups or public link. Stop if the destination is shared or unrelated. Never make activity public.
- When the Site origin is available, use only its canonical HTTPS origin. Confirm the physical workspace path used by the running desktop viewer. Use a build with Relay support for this operating system. If **Settings** has no **Relay** tab, close the window and [run PeekPal again](../../docs/guide.md#from-a-terminal). Use a checkout of the same release for the helper. If the computer is unavailable, a new private Worker can be installed with publishing disabled until the computer is ready. Report that distinction.

### 2. Prepare a publishing key

Run on the owner’s Windows PC or Mac under the viewer’s OS account. In a clean checkout with dependencies installed, use the physical path of the watched workspace and the verified private Site origin. The setup command uses the same Godot runtime as PeekPal.

```sh
node web/relay/provision.mjs "/path/to/workspace" "https://your-site.your-account.chatgpt.site" prepare
```

On Windows a workspace path can look like `C:/Users/me/Projects/demo`. The helper creates or reuses the local publishing key and prints only its verifier. Windows protects access with current-user DPAPI in private files under `~/.peekpal/skills/`. macOS uses Keychain.

For a first publisher set the Site secret `PEEKPAL_PUBLISHER_SHA256` to the verifier using Sites. It takes effect on deployment. Reuse a working guard. Replacing a deployed key disconnects its computer and requires explicit owner approval. For a service-token refresh try connecting with the current key first.

**Sharing a Site between Mac and Windows** requires the updated Worker. With the owner’s approval, keep the existing primary verifier and add the second computer’s verifier as the secret `PEEKPAL_WINDOWS_PUBLISHER_SHA256`. Do not overwrite either occupied slot or rotate the service token. Deploy the additive `0001_windows_flight.sql` migration with the Worker. Each authorized publisher has one current snapshot, voice window and Git request. The ten-second quiet cleanup and 15-second lease apply separately to each key. Multiple windows using one key still take turns. Keep both computers sharing to test concurrent updates.

Updated iPhones request both feeds on the same authenticated socket. Browsers and older phones keep a single feed. Update the Site before the phone. Look for **Relay · 2** while both computers are publishing and check that stopping one leaves the other live. This change adds a second database read per subscription check and can carry two audio streams. No additional viewing token is needed.

If a different relay is saved, stop and confirm the intended switch. Only with owner approval, append `--replace "$previous_origin"` after **both** `prepare` and `connect`, using the exact saved origin. Leave the old connection in place until verification succeeds. A legacy temporary grant must be stopped first.

### 3. Deploy only when needed

1. Use the Sites source workflow for a Worker ES module. Preserve the generated `.openai/hosting.json` project ID. Bind D1 as `"d1": "DB"` and omit `static`.
2. From `web/relay/` copy `build.mjs`, `public/plane.html`, `public/manifest.webmanifest`, the three `public/plane-*.png` icons, `src/schema.mjs`, `src/worker.mjs` and `drizzle/`, preserving paths. Include `public/music/` when referenced by the build. Use the [private viewer build](../README.md#development) if assets are missing. Keep the computer helpers, local settings, Node server, database and workspace files out of the Site.
3. Run `node build.mjs --push` in the Site checkout. Confirm `dist/server/index.js` and `dist/.openai/hosting.json`. Package and publish privately using Sites, including the D1 migration. Verify the deployed origin, owner-only audience and version. A missing writer verifier blocks writes. Never remove that guard to get a successful connection.

For an explicitly requested viewer update, deploy the requested revision to the same owner-private project with its existing credentials, audience and data. Confirm the signed-in root links the manifest and serves both manifest and icons. [PeekPal Live](../README.md#install-plane) loads that version on the next fresh launch. A public Pages deployment never updates this Site.

Deploy the Worker and live page together with the push build before updating the computer and iPhone. Reload the web viewer. The computer sends filtered changes even without viewers and skips periodic uploads. After ten seconds without changes the next read clears stale activity and shows Waiting for updates. All live viewers need an authenticated WebSocket, even with Voice off. The same connection carries optional speech. The viewer makes no separate audio request for speech. The Worker still checks D1 while a viewer is connected. While sharing, the desktop opens an authenticated WebSocket at `/api/publisher` to receive Git request IDs. Relay checks for requests about once a second even without viewers. The desktop posts the filtered reply separately to `/api/flight`. Only the requesting viewer can retrieve it, once within 12 seconds. For an upgrade from 6.0.0, apply the pending D1 migration with the Worker. Keep existing credentials. Only a second publisher needs a second key.

### 4. Connect the computer automatically

Recheck the exact deployed origin, owner and owner-only audience with Sites. The local probes verify the writer guard only. Retrieve the service token privately from the matching Site. Create a missing token only on an explicit request such as the prompt above. Never rotate an existing token without an explicit rotation request. Rotation disconnects all existing clients.

Supply the token and one newline through private stdin to this command. Keep the value out of chat, logs, arguments, environment variables, clipboard and files. Use a non-logging pipe. With an interactive terminal, disable input echo before supplying anything and restore it on exit. If no private channel is available, stop before sending the token.

```sh
node web/relay/provision.mjs "/path/to/workspace" "https://your-site.your-account.chatgpt.site" connect
```

For an interactive handoff wait for the hidden-input prompt before sending the token. The helper uses two empty probes and refuses redirects. It saves verified access under the current OS account. If verification fails, check the origin, guard and token before retrying. Never print either key.

- **Stopped** stays stopped across setup and credential changes. Respect it. Only the owner’s **Start** resumes publishing.
- For an open viewer, verify **Sites live**, a changed sequence after a new event at `/api/flight` and access in the owner’s signed-in browser. Never print activity payloads. If the desktop is closed, report saved access and verify live publishing when it next opens. Distinguish a verified deployment, saved connection and live feed in your report. Give the owner the viewer link.
- The computer sends the Site-wide viewing token to the paired iPhone over direct Wi-Fi only after confirming the publishing guard. The writer key stays on the computer. If a phone is lost, have the owner request rotation of the service token, repeat setup and reconnect trusted devices over Wi-Fi. Forgetting local access cannot revoke a token already on a phone.

### Manual fallback

In **Settings → Relay → Advanced**, enter the HTTPS Site origin, choose **Connect**, then send **Copy request** to Codex and keep Settings open. Requests expire after five minutes. Choose **Connect** again for a fresh one.

For this path, verify the same owner, workspace, exact origin and writer as above. Check the request ID is 16 lowercase hexadecimal characters. On Windows, run the same `connect` command with `--request <id>` appended. Only the waiting Settings request for this workspace and origin can accept the response. On Mac, in the physical workspace under the same OS account, run `/bin/sh "$repo/web/relay/authorize.sh" "$origin" "$request"` with the same private stdin precautions **instead of** the automatic `connect` command. Let the waiting desktop verify and save the connection. Confirm the result as above.
