// Exercise desktop Settings with a real relay operator and an isolated phone.
import assert from 'node:assert/strict'
import test from 'node:test'
import { promisify } from 'node:util'
import { execFile } from 'node:child_process'
import { createServer } from 'node:net'
import { createServer as gateway } from 'node:http'
import { createServer as secureGateway } from 'node:https'
import WebSocket, { WebSocketServer } from 'ws'
import worker, { subscribe } from '../src/worker.mjs'
import { join } from 'node:path'
import { mkdirSync, existsSync, mkdtempSync, rmSync, readdirSync, cpSync, readFileSync, writeFileSync } from 'node:fs'
import { installForTest } from '../../../tests/godot.js'
import { slashes } from '../../../app/scripts/runtime.mjs'
import { godot } from '../../../tests/app.js'
import { storyHome, fixtureArgs } from '../../../tests/story-home.js'
import { start } from '../server.mjs'
import { openStore } from '../src/store.mjs'

const windows = process.platform === 'win32'
const run = promisify(execFile)
const root = join(import.meta.dirname, '../../..')

test('Settings to direct iPhone, automatic Node and private Sites fallback', {
  skip: !windows && process.platform !== 'darwin', timeout: 135000,
}, async t => {
  let removeHome
  const { home, env, project, chat, user, claudeChat, claudeUser } = storyHome({ after: fn => { removeHome = fn } })
  if (windows) env.APPDATA = home
  const history = windows ? join(home, '.peekpal') : mkdtempSync('/tmp/pp-approve-')
  if (windows) {
    env.TEST_HANDOFF = join(home, 'handoff.cjs')
    writeFileSync(env.TEST_HANDOFF, `const [workspace, origin, id, history] = process.argv.slice(2)
const result = require('node:child_process').spawnSync(${JSON.stringify(godot)}, [
  '--headless', '--path', ${JSON.stringify(join(home, 'app'))}, '--script', ${JSON.stringify(join(import.meta.dirname, '../provision-sites.gd'))},
  '--', workspace, origin, 'windows', 'connect', '--request', id, '--history-home', history,
], { input: 'test-site-access-token\\n', timeout: 12000, windowsHide: true })
process.exitCode = result.status ?? 1`)
  }
  env.TEST_AUTHORIZE = join(import.meta.dirname, '../authorize.sh')
  if (!windows) t.after(async () => {
    const dir = join(history, 'plane-web')
    for (const name of existsSync(dir) ? readdirSync(dir) : []) {
      if (name.endsWith('.sock')) await run('/usr/bin/git', ['credential-cache','--socket',join(dir,name),'exit'], { env }).catch(() => {})
    }
    rmSync(history, { recursive: true, force: true })
  })
  const app = join(home, 'app')
  const file = join(home, 'node.sqlite')
  const db = openStore(file)
  const relay = await start({ file, host: '127.0.0.1', origin: undefined, port: 0 })
  env.TEST_NODE = process.execPath
  env.TEST_CLI = join(import.meta.dirname,'../server.mjs')
  env.PEEKPAL_DB = file
  env.TEST_HTTP = relay.origin
  t.after(async () => {
    await relay.close()
    db.close()
  })
  // Simulate Sites dispatch on loopback. Only the service credential can
  // reach a GET. Feed the phone the same current flight as the Node viewer.
  const siteDb = openStore(join(home, 'site.sqlite'))
  t.after(() => siteDb.close())
  let claims = 0
  let verifier
  env.TEST_SITE_MODE = join(home, 'gateway-mode')
  const site = gateway(async (req, res) => {
    if (req.url === '/api/publisher/claim') {
      if (++claims === 1) return res.writeHead(503).end('Restarting')
      const response = await fetch(relay.origin + req.url, { method: 'POST', headers: { authorization: req.headers.authorization } })
      res.writeHead(response.status)
      return res.end(await response.text())
    }
    const read = req.method === 'GET'
    if (req.headers['oai-sites-authorization'] !== 'Bearer test-site-access-token' ||
        req.headers.authorization || (read && req.headers['x-peekpal-publisher'])) return res.writeHead(403).end()
    if (read && existsSync(env.TEST_SITE_MODE)) {
      const mode = readFileSync(env.TEST_SITE_MODE, 'utf8')
      if (mode === 'revoked') return res.writeHead(403).end()
      if (mode === 'old' && req.url.endsWith('events=5')) return res.end(JSON.stringify({ snapshot: { ready: true } }))
    }
    const request = new Request('https://fixture.owner.chatgpt.site' + req.url, {
      method: req.method, headers: req.headers, body: read ? undefined : req, duplex: 'half',
    })
    const data = await worker.fetch(request, { DB: read ? db : siteDb, PEEKPAL_PUBLISHER_SHA256: verifier })
    res.writeHead(data.status, Object.fromEntries(data.headers))
    res.end(await data.text())
  })
  await new Promise(done => site.listen(0, '127.0.0.1', done))
  t.after(() => site.close())
  env.TEST_SITES = 'http://127.0.0.1:' + site.address().port
  // Exercise the background HTTPClient over TLS. Only trust this test's certificate.
  env.TEST_CERT = join(home, 'relay.crt')
  const key = join(home, 'relay.key')
  const openssl = windows ? [process.env.ProgramFiles, join(process.env.LOCALAPPDATA, 'Programs')]
    .map(folder => join(folder, 'Git/usr/bin/openssl.exe')).find(existsSync) : 'openssl'
  await run(openssl ?? 'openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', key, '-out', env.TEST_CERT,
    '-days', '1', '-subj', '/CN=localhost'])
  const quiet = openStore(':memory:')
  t.after(() => quiet.close())
  const runId = 'a'.repeat(32)
  const counts = { active: 0, failed: 0, questions: 0, tools: 0 }
  const snapshot = { ready: true, codex: counts, claude: counts, lead: 'codex', kind: 'command', commits: 0,
    flight: { cursor: 0, crew: [], recent: [] }, voice: { state: 'listening' } }
  let sequence = 0
  function postLine(id, first, chunks, end) {
    if (id) {
      snapshot.story = { text: 'Line ' + id, points: [] }
      snapshot.voice.line = { id, first, chunks, end }
    }
    const now = Date.now()
    quiet.prepare('INSERT OR REPLACE INTO flight VALUES (1,?,?,?,?)').bind(runId, ++sequence, now,
      JSON.stringify({ ...snapshot, onChange: 1, listenUntil: now + 12000 })).run()
  }
  const frames = [], timers = []
  let began, upgrades = 0
  const mode = () => existsSync(env.TEST_SITE_MODE) ? readFileSync(env.TEST_SITE_MODE, 'utf8') : ''
  const secure = secureGateway({ key: readFileSync(key), cert: readFileSync(env.TEST_CERT) }, async (req, res) => {
    if (mode() === 'down') return res.writeHead(503).end()
    if (req.url === '/api/stream') return res.writeHead(['old','revoked'].includes(mode()) ? 403 : 426).end()
    assert.fail('the phone may only probe a failed upgrade, never download voice over HTTP')
  })
  const sockets = new WebSocketServer({ server: secure })
  sockets.on('connection', (socket, req) => {
    socket.on('error', () => {})
    assert.match(req.url, /^\/api\/stream[?]activity=[34]&notify=1(&voice=2)?$/)
    assert.equal(req.url.includes('activity=4'), req.headers['x-peekpal-original'] === '1')
    if (mode() === 'old' || mode() === 'revoked') return socket.close(1008)
    if (mode() === 'down') return socket.terminate()
    const token = req.headers['oai-sites-authorization']
    if (token === 'Bearer fixture-both') {
      assert.equal(req.headers['x-peekpal-feeds'], '2')
      const shared = openStore(':memory:')
      shared.prepare(readFileSync(join(root,'web/relay/drizzle/0001_windows_flight.sql'),'utf8')).bind().run()
      const put = (seq) => {
        for (const [i,table] of ['flight','windows_flight'].entries()) {
          const voice = seq === 1 ? {state:'ready'} : {state:'listening', line:{
            id:1, first:0, chunks:[Buffer.from([i+1,0]).toString('base64')], end:true}}
          const story = { text: seq === 1 ? '' : ['Mac progress','Windows progress'][i], points:[] }
          shared.prepare('INSERT OR REPLACE INTO '+table+' VALUES (1,?,?,?,?)')
            .bind(String(i).repeat(32),seq,Date.now(),JSON.stringify({...snapshot, story, voice, listenUntil:Date.now()+12000})).run()
        }
      }
      put(1)
      const timer = setTimeout(() => put(2), 160)
      subscribe(socket, new URL(req.url,'https://fixture.owner.chatgpt.site'),shared,req.headers['x-peekpal-original'] === '1',true,true)
      socket.on('close', () => { clearTimeout(timer); shared.close() })
      return
    }
    if (token) {
      assert.ok(['Bearer fixture-quiet', 'Bearer test-site-access-token'].includes(token))
      const trial = token === 'Bearer fixture-quiet'
      if (trial && ++upgrades === 1) {
        began = Date.now()
        postLine()
        quiet.prepare("UPDATE flight SET received=?").bind(began - 30000).run()
        timers.push(setTimeout(() => postLine(1, 0, ['AQI='], true), 5200))
      }
      const original = socket.send.bind(socket)
      socket.send = value => {
        if (typeof value === 'string') assert.doesNotMatch(value, /"chunks"/)
        original(value)
        if (!trial || typeof value === 'string') return
        const frame = Buffer.from(value)
        const offset = 4 + frame.readUInt32LE()
        const { audio, first } = JSON.parse(frame.subarray(4, offset))
        const n = audio === 1 ? 0 : first + (frame.length - offset) / 24000
        frames.push({ n, at: Date.now(), length: frame.length })
        // Rotate after two chunks. The new socket resends the overlap,
        // then supplies a full five-chunk window with a large event header.
        if (n === 2 && upgrades === 1) return socket.close(1000, 'Renew')
        if (n >= 9) return
        const count = n === 2 ? 7 : n + 1
        const start = Math.max(0, count - 5)
        const chunks = Array.from({ length: count - start }, (_, i) => Buffer.alloc(24000, start + i + 1).toString('base64'))
        postLine(2, start, chunks, count === 9)
        if (count === 7) quiet.prepare("UPDATE flight SET snapshot=json_set(snapshot,'$.story.points',json(?))")
          .bind(JSON.stringify(['x'.repeat(14000)])).run()
      }
      subscribe(socket, new URL(req.url, 'https://example.owner.chatgpt.site'), trial ? quiet : db, req.headers['x-peekpal-original'] === '1')
      return
    }
    const peer = new WebSocket(relay.origin.replace('http:', 'ws:') + req.url, { headers: { authorization: req.headers.authorization, 'x-peekpal-original': req.headers['x-peekpal-original'] ?? '' } })
    peer.on('message', (body, binary) => socket.send(binary ? body : body.toString()))
    peer.on('error', () => socket.terminate())
    peer.on('close', () => socket.close())
    socket.on('close', () => peer.terminate())
  })
  const monitor = setInterval(() => {
    for (const client of sockets.clients) {
      if (mode() === 'down') client.terminate()
      if (mode() === 'revoked') client.close(1008)
    }
  }, 100)
  t.after(() => {
    clearInterval(monitor)
    timers.forEach(clearTimeout)
    for (const client of sockets.clients) client.terminate()
    sockets.close()
  })
  await new Promise(done => secure.listen(0, '127.0.0.1', done))
  t.after(() => secure.close())
  t.after(removeHome)
  env.TEST_TLS_PORT = String(secure.address().port)
  installForTest(app, env)
  mkdirSync(join(app, 'listening'))
  for (const item of ['message', 'commit', ...readdirSync(join(app, 'plane')).filter(f => f.endsWith('.ogg')).map(f => f.slice(0, -4))]) writeFileSync(join(app, 'listening', item + '.m4a'), item)
  for (const file of ['phone.gd','fonts']) cpSync(join(root,'experiments/iphone',file),join(app,file),{recursive:true})
  const port = await new Promise(done => {
    const server = createServer().listen(0,'127.0.0.1',() => {
      const { port } = server.address()
      server.close(() => done(port))
    })
  })
  function substitute(path, before, after) {
    const target = join(app,'common',path)
    const original = readFileSync(target,'utf8')
    const edited = original.replace(before,after)
    assert.notEqual(edited, original)
    writeFileSync(target,edited)
  }
  // The helper has its own separate macOS probe. Keep the integration
  // test inside the disposable HOME, including the simulated secret store.
  if (!windows) substitute('relay_access.gd', '"$helper" "$2"', '/bin/sh "$HOME/helper" "$2"')
  writeFileSync(join(home,'helper'), `while IFS='=' read -r key value; do
  case "$key" in username) name=$value ;; password) secret=$value ;; esac
done
case "$1" in
  store) echo "password=$secret" > "$HOME/$name" ;;
  get) cat "$HOME/$name" ;;
  erase) unlink "$HOME/$name" ;;
esac`)
  substitute('iphone/link.gd','47631',String(port))
  substitute('iphone/mac.gd',/func listen\(\) -> void:[\s\S]*?\n# The phone's owner/, `func listen() -> void:
	if address != "": return
	assert(server.listen(Link.PORT,"127.0.0.1") == OK)
	address = "127.0.0.1"

# The phone's owner`)
  substitute('relay_approval.gd','request(url + path,','request(OS.get_environment("TEST_SITES" if Address.sites(url) or path.ends_with("/claim") else "TEST_HTTP") + path,')
  substitute('settings_screen.gd','pair_request.request(pair_owner.origin() +','pair_request.request(OS.get_environment("TEST_HTTP") +')
  // These fixture origins only route activity uploads through the mock gateways.
  substitute('sites.gd','headers.append("X-PeekPal-Project: " + project_id)','pass')
  substitute('sites.gd','http.request(endpoint,','http.request(OS.get_environment("TEST_SITES" if destination == "Sites" else "TEST_HTTP") + "/api/flight",')
  substitute('iphone/relay_listener.gd', 'if client.connect_to_host(host.get_slice(":",0), port, TLSOptions.client())',
    `var cert := X509Certificate.new()
			assert(cert.load(OS.get_environment("TEST_CERT")) == OK)
			if client.connect_to_host("127.0.0.1", int(OS.get_environment("TEST_TLS_PORT")), TLSOptions.client(cert,"localhost"))`)
  substitute('iphone/relay_listener.gd', 'if socket.connect_to_url(url, TLSOptions.client())',
    `var cert := X509Certificate.new()
		assert(cert.load(OS.get_environment("TEST_CERT")) == OK)
		if socket.connect_to_url("wss://127.0.0.1:" + OS.get_environment("TEST_TLS_PORT") + path, TLSOptions.client(cert,"localhost"))`)
  chat(user('test'))
  chat(user('another active chat'))
  claudeChat(claudeUser('test'),project.replace(/[^a-zA-Z0-9]/g,'-'))
  const args = ['--headless','--path',app]
  await run(godot,[...args,'--import'],{env,timeout:26000})
  const trial = await run(godot, [...args, '--script', join(root, 'tests/relay_phone.gd'), '--', '--adaptive'], { env, timeout: 20000 })
  assert.doesNotMatch(trial.stderr, /SCRIPT ERROR|ERROR:/)
  assert.match(trial.stdout, /Quiet loop checks/)
  t.diagnostic(trial.stdout.trim().split('\n').at(-1))
  assert.deepEqual(frames.map(frame => frame.n), [0, 1, 2, 2, 7, 8, 9])
  assert.ok(frames[0].at - began >= 5000)
  assert.ok(frames[4].length > 128 * 1024)
  assert.equal(upgrades, 2)
  t.diagnostic('Quiet interval before binary voice in ms: ' + (frames[0].at - began))
  const setup = await run(godot,[...args,'--script',join(root,'web/relay/provision-sites.gd'),'--',
    slashes(project),'https://fixture.owner.chatgpt.site',windows ? 'windows' : String(process.getuid()),'prepare','--history-home',slashes(history)],{env,timeout:9000})
  verifier = setup.stdout.match(/PEEKPAL_PUBLISHER_SHA256=([a-f0-9]{64})/)[1]
  const result = await run(godot,[...args,'--script',join(root,'tests/relay_phone.gd'),'--',...fixtureArgs(env, history), '--project='+slashes(project),'--view=plane'],{env,timeout:85000})
  assert.doesNotMatch(result.stderr,/SCRIPT ERROR|ERROR:/)
  for (const engine of ['qwen', 'kokoro']) assert.ok(result.stdout.includes('Relay voice pacing passed for ' + engine))
  assert.match(result.stdout, /Two Codex chats assigned distinct planes/)
  assert.match(result.stdout,/Sites fallback restored and direct Wi-Fi resumed/)
  for (const agent of ['codex', 'claude']) assert.ok(result.stdout.includes('Foreground and background voice passed for ' + agent))
  assert.match(result.stdout, /Direct to Relay recovery passed/)
  assert.match(result.stdout, /Temporary Relay outage recovered/)
  assert.match(result.stdout, /Both Sites publishers reached the foreground and locked player/)
  assert.match(result.stdout, /Revoked listener stopped and denied upgrades stayed offline/)
  assert.ok(claims >= 2)
  assert.match(result.stdout,/Browser paired from Settings/)
  assert.match(result.stdout,/Node approved and remembered/)
  assert.match(result.stdout,/Guarded Site approved and remembered/)
  assert.match(result.stdout,/stop and forget passed/)
})
