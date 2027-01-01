// Exercise the same one-shot helper and running viewer as a local Codex install.
// Windows uses real DPAPI. Replace Mac Keychain and the private Sites gateway in this disposable HOME.
import assert from 'node:assert/strict'
import test from 'node:test'
import { execFile, spawn } from 'node:child_process'
import { createHash } from 'node:crypto'
import { once } from 'node:events'
import { readFileSync, writeFileSync, mkdirSync, readdirSync, renameSync, utimesSync } from 'node:fs'
import { createServer } from 'node:http'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { promisify } from 'node:util'
import { installForTest } from '../../../tests/godot.js'
import { slashes } from '../../../app/scripts/runtime.mjs'
import { godot } from '../../../tests/app.js'
import { storyHome, fixtureArgs } from '../../../tests/story-home.js'
import worker from '../src/worker.mjs'
import { openStore } from '../src/store.mjs'

const root = join(import.meta.dirname, '../../..')
const run = promisify(execFile)
const sha = text => createHash('sha256').update(text).digest('hex')
const windows = process.platform === 'win32'

test('Windows protects Relay secrets and refuses a missing writer', { skip: !windows }, async t => {
  const { home, env } = storyHome(t)
  env.APPDATA = home
  const app = join(home, 'app')
  installForTest(app, env)
  const args = ['--headless', '--path', app]
  await run(godot, [...args, '--import'], { env, timeout: 30000 })
  const result = await run(godot, [...args, '--script', join(root, 'tests/relay_windows.gd')], { env, timeout: 24000 })
  assert.doesNotMatch(result.stderr, /SCRIPT ERROR|ERROR:/)
  assert.match(result.stdout, /Windows Relay credentials passed/)
})

test('Codex connects a live desktop, respects Stop and keeps credentials out of Settings', {
  skip: !windows && process.platform !== 'darwin', timeout: 150000,
}, async t => {
  let removeHome
  const { home, project, env, chat, user } = storyHome({ after: fn => { removeHome = fn } })
  if (windows) env.APPDATA = home
  chat(user('sample workspace'))
  const other = join(home, 'other')
  mkdirSync(other)
  const app = join(home, 'app')
  installForTest(app, env)
  const first = 'https://first.owner.chatgpt.site'
  const second = 'https://second.owner.chatgpt.site'
  let token = 'fixture-private-token-only'
  const databases = new Map([first, second].map((url, i) => [url, openStore(join(home, i + '.sqlite'))]))
  const writers = new Map()
  let redirect = false, redirected = false, active = 0, cleared = 0, pendingStop = false
  let log = '', child, closed
  const action = command => {
    writeFileSync(join(home, 'draft'), command)
    renameSync(join(home, 'draft'), join(home, 'action'))
  }
  async function until(condition) {
    const end = Date.now() + 8000
    while (!condition()) {
      if (Date.now() > end || child?.exitCode != null) assert.fail('Viewer transition failed: ' + log.slice(-900))
      await wait(60)
    }
  }
  const server = createServer(async (req, res) => {
    if (req.url === '/redirect') { redirected = true; return res.writeHead(401).end() }
    if (redirect) return res.writeHead(307, { location: '/redirect' }).end()
    if (req.headers['oai-sites-authorization'] !== 'Bearer ' + token) return res.writeHead(401).end()
    const origin = 'https://' + req.url.slice(1)
    const data = databases.get(origin)
    // This HTTP-only setup gateway has no publisher socket.
    delete req.headers['x-peekpal-project']
    const request = new Request(origin + '/api/flight', { method: 'POST', headers: req.headers, body: req, duplex: 'half' })
    const result = await worker.fetch(request, { DB: data, PEEKPAL_PUBLISHER_SHA256: writers.get(origin) })
    if (result.status === 400 && pendingStop) {
      pendingStop = false
      action('Stop')
      await until(() => log.includes('stopped'))
    }
    if (result.ok) {
      if (data.prepare('SELECT snapshot FROM flight').bind().first()?.snapshot === 'null') cleared++
      else active++
    }
    res.writeHead(result.status, Object.fromEntries(result.headers))
    res.end(await result.text())
  })
  server.listen(0,'127.0.0.1')
  await once(server,'listening')
  t.after(async () => {
    if (child?.exitCode === null) child.kill()
    if (closed) await closed
    server.closeAllConnections()
    server.close()
    for (const data of databases.values()) data.close()
  })
  t.after(removeHome)
  env.TEST_GATEWAY = 'http://127.0.0.1:' + server.address().port + '/'
  function patch(name, before, after) {
    const path = join(app, 'common', name + '.gd')
    const current = readFileSync(path, 'utf8')
    assert.ok(current.includes(before))
    writeFileSync(path, current.replace(before, after))
  }
  if (!windows) patch('relay_access','"$helper" "$2"', '/bin/sh "$HOME/helper" "$2"')
  writeFileSync(join(home,'helper'), `while IFS='=' read -r k v; do
  case "$k" in username) name=$v ;; password) secret=$v ;; esac
done
case "$1" in
 store) echo "password=$secret" > "$HOME/$name" ;;
 get) cat "$HOME/$name" ;;
 erase) unlink "$HOME/$name" ;;
esac`)
  // Godot can fail to connect just after a helper program ran. Refuse the first try of every setup request and Stop.
  const gateway = 'OS.get_environment("TEST_GATEWAY")', refused = '"http://127.0.0.1:1/"'
  // Windows times out on a closed TCP port. Inject the same Godot result directly.
  if (windows) {
    // Lose the response to the empty writer probe, after the first probe succeeded.
    patch('relay_approval','if request(url + path,',`if tries == 0:
		completed.call_deferred(RESULT_CONNECTION_ERROR if checking_writer else RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())
		return
	if request(${gateway} + url.trim_prefix("https://"),`)
    patch('sites','if http.request(endpoint,',`if clear and tries == 0:
		completed.call_deferred(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())
		return
	if http.request(${gateway} + origin().trim_prefix("https://"),`)
  } else {
  patch('relay_approval','request(url + path,',`request((${refused} if tries == 0 else ${gateway}) + url.trim_prefix("https://"),`)
  patch('sites','http.request(endpoint,',`http.request((${refused} if clear and tries == 0 else ${gateway}) + origin().trim_prefix("https://"),`)
  }
  const args = ['--headless','--path',app]
  await run(godot,[...args,'--import'],{env,timeout:30000})
  const setup = async (mode, origin, { workspace = project, previous, input = token, success = true } = {}) => {
    const params = [godot, ...args, '--script', join(root,'web/relay/provision-sites.gd'), '--',
      slashes(workspace), origin, windows ? 'windows' : String(process.getuid()), mode]
    if (previous) params.push('--replace', previous)
    if (windows) params.push('--history-home', slashes(join(home, '.peekpal')))
    const helper = windows ? spawn(godot, params.slice(1), { env, windowsHide: true, timeout: 16000 })
      : spawn('/bin/sh', ['-c', 'cat | "$@"', 'setup', ...params], { env, timeout: 16000 })
    let output = ''
    for (const stream of [helper.stdout, helper.stderr]) stream.on('data', chunk => { output += chunk })
    helper.stdin.end(mode === 'connect' ? input + '\n' : '')
    const [status] = await once(helper, 'close')
    assert.ok(!output.includes(token))
    assert.equal(status, success ? 0 : 1, output.slice(-700))
    assert.doesNotMatch(output, /SCRIPT ERROR/)
    if (mode === 'prepare' && success) writers.set(origin, output.match(/PEEKPAL_PUBLISHER_SHA256=([a-f0-9]{64})/)[1])
  }
  async function launch() {
    log = ''
    child = spawn(godot,[...args,'--script',join(root,'tests/auto_sites.gd'),'--',...fixtureArgs(env), '--project='+slashes(project),'--view=plane'],{env,timeout:55000})
    closed = once(child,'close')
    for (const stream of [child.stdout,child.stderr]) stream.on('data', chunk => { log += chunk })
    await until(() => log.includes('ready'))
  }
  async function exitViewer() {
    action('quit')
    assert.equal((await closed)[0], 0)
    assert.ok(!log.includes(token))
    assert.doesNotMatch(log,/SCRIPT ERROR|ERROR:/)
  }
  await launch()
  await setup('prepare',first)
  await setup('connect',first,{input:'incorrect-token-value',success:false})
  await setup('connect',first,{input:'short',success:false})
  const guard = writers.get(first)
  writers.set(first, '0'.repeat(64))
  await setup('connect',first,{success:false})
  writers.set(first, guard)
  redirect = true
  await setup('connect',first,{success:false})
  redirect = false
  assert.ok(!redirected && !active)
  // One relay for the computer, whichever project Codex works in.
  await setup('connect',first,{workspace:other})
  await until(() => log.includes('live ' + first))
  const original = log.match(/live https:\/\/first.owner.chatgpt.site (\w+)/)[1]
  await setup('connect',first)
  await wait(1800)
  action('check')
  await until(() => log.includes('checked ' + original))
  await setup('prepare',second,{success:false})
  await setup('prepare',second,{previous:first})
  await setup('connect',second,{success:false})
  await setup('connect',second,{previous:first})
  await until(() => log.includes('live ' + second))
  const dir = join(home,'.peekpal/skills')
  const pref = join(dir,readdirSync(dir).find(name => /^relay-\w+\.json$/.test(name)))
  assert.ok(!readFileSync(pref,'utf8').includes(token))
  if (windows) {
    const secrets = readdirSync(dir).filter(name => name.endsWith('.dpapi'))
    assert.equal(secrets.length, 2)
    for (const name of secrets) assert.ok(!readFileSync(join(dir, name), 'utf8').includes(token))
  }
  await exitViewer()
  // Simulate the previous publisher timing out before the next launch.
  databases.get(second).prepare('UPDATE flight SET received=1').bind().run()
  await launch()
  await until(() => log.includes('live ' + second))
  const clears = cleared
  pendingStop = true
  await setup('connect',second,{success:false})
  await until(() => cleared > clears)
  await exitViewer()
  const published = active
  await launch()
  await until(() => log.includes('stopped'))
  token = 'refreshed-private-token-only'
  await setup('connect',second)
  await wait(1800)
  assert.equal(active,published)
  action('Start')
  await until(() => log.includes('live ' + second))
  async function refreshBeforePoll(value) {
    log = ''
    action('hold')
    await until(() => log.includes('held'))
    token = value
    await setup('connect',second)
  }
  await refreshBeforePoll('new-before-stop-token')
  // A rejected change must leave Stop available while a refresh is pending.
  action('change')
  await until(() => log.includes('Sites sign-in needed'))
  action('Stop')
  await until(() => log.includes('stopped'))
  await wait(1800)
  assert.match(JSON.parse(readFileSync(pref, 'utf8')).relay, / stopped$/)
  assert.ok(!log.includes('live '))
  await refreshBeforePoll('new-before-forget-token')
  // Another folder's relay from 5.0.0, with its keys.
  const older = join(dir, 'relay-' + sha('older folder') + '.json'), entry = 'https://old.owner.chatgpt.site ' + 'a'.repeat(32)
  writeFileSync(older, JSON.stringify({ relay: entry, version: 1 }), { mode: 0o600 })
  utimesSync(older, 1000, 1000)
  if (!windows) for (const name of [entry, 'publisher https://old.owner.chatgpt.site']) writeFileSync(join(home, sha(older + '\n' + name)), 'password=older')
  action('forget')
  await until(() => log.includes('forgotten'))
  await exitViewer()
  for (const name of readdirSync(dir).filter(name => /^relay-\w+\.json$/.test(name))) assert.equal(JSON.parse(readFileSync(join(dir, name), 'utf8')).relay, '')
  if (windows) assert.deepEqual(readdirSync(dir).filter(name => name.endsWith('.dpapi')), [])
  assert.deepEqual(readdirSync(home).filter(name => /^[a-f0-9]{64}$/.test(name)),[])
  await launch()
  action('empty')
  await until(() => log.includes('empty'))
  await exitViewer()
})
