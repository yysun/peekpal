// The Node launcher with a stand-in for Godot, so no window opens. windows.test.mjs opens a real one there.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFile, execFileSync, spawn } from 'node:child_process'
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, realpathSync, rmSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { install, source } from './app.js'
import { promisify } from 'node:util'
import { pathToFileURL } from 'node:url'
import { cleanViewerCopies, viewerCopy } from '../app/scripts/viewer-copy.mjs'

// Set LAUNCH_NODE to try the launcher on an older Node than the tests need.
const node = process.env.LAUNCH_NODE || process.execPath
const mac = { skip: process.platform !== 'darwin' }

// It logs what the viewer logs, and answers requests until its log is gone.
const FAKE = `#!/bin/bash
root="$(cd "$(dirname "$0")/../../.." && pwd -P)"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --import) exit 9 ;;
    --path) app=$2 ;;
    --cache-token=*) token=\${1#*=} ;;
    --log-file) log=$2 ;;
    --view=*) view=\${1#*=} ;;
    --request=*) request=\${1#*=} ;;
  esac
  echo "$1" >> "$root/args"; shift
done
pin="$app/.peekpal-viewers/$token"
if [[ -e "$root/hold" ]]; then
  echo "$$" > "$root/waiting"
  while [[ -e "$root/hold" ]]; do sleep 0.05; done
fi
mv "$pin" "$pin.$$" || exit 10
printf 'viewer %s\\nview %s\\nnarrator off\\nstartup ready\\n%s\\n' $$ "\${view:-plane}" "$(cat "$root/state" 2>/dev/null || echo 'watching 2')" > "$log"
while [[ -e "$log" ]]; do
  if [[ -e "$request" ]]; then echo "view $(cat "$request")" >> "$log"; rm "$request"; fi
  sleep 0.1
done
`

function setup(t) {
  const home = realpathSync(mkdtempSync(join(tmpdir(), 'peekpal launch ')))
  const bundle = join(home, 'bundle'), app = join(home, 'Fake.app/Contents'), project = join(home, 'my $(project)')
  const cache = join(home, 'Library/Caches/PeekPal/windows')
  const dir = () => join(cache, readdirSync(cache)[0]), log = () => readFileSync(join(dir(), 'peekpal.log'), 'utf8')
  const pid = () => Number(/^viewer (\d+)/m.exec(log())[1])
  t.after(() => {
    try { process.kill(pid()) } catch {}
    rmSync(home, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 })
  })
  for (const folder of [bundle, join(app, 'MacOS'), project, join(home, '.codex')]) mkdirSync(folder, { recursive: true })
  for (const file of ['live.mjs', 'runtime.mjs', 'splash.mjs', 'viewer-copy.mjs']) cpSync(join(source, 'scripts', file), join(bundle, 'scripts', file))
  for (const file of ['project.godot', 'main.tscn', 'kart/kit/race.scn', 'kart/kit/race-future.scn'])
    cpSync(join(source, file), join(bundle, file))
  // Exercise the real PeekPal cache with a stand-in engine.
  const runtime = join(home, 'node_modules/godotpal')
  cpSync(join(import.meta.dirname, '../node_modules/godotpal'), runtime, { recursive: true })
  writeFileSync(join(runtime, 'engine.mjs'), "export const root = () => process.env.HOME, platformKey = () => 'test', version = 'test'\nexport const resolveEngine = () => " + JSON.stringify(join(app, 'MacOS/Godot')))
  writeFileSync(join(app, 'MacOS/Godot'), FAKE, { mode: 0o755 })
  writeFileSync(join(app, 'Info.plist'), `<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleExecutable</key><string>Godot</string>
<key>CFBundleIdentifier</key><string>test.peekpal.fake</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>`)
  const launch = (args = [], { cwd = project, env = {} } = {}) => new Promise(done => {
    const child = spawn(node, [join(bundle, 'scripts/live.mjs'), ...args], { cwd, env: { HOME: home, ...env } })
    let out = '', err = ''
    child.stdout.on('data', data => { out += data })
    child.stderr.on('data', data => { err += data })
    child.on('close', code => done({ code, out, err }))
  })
  return { home, bundle, project, cache, dir, log, pid, launch }
}

test('the public launcher rejects storage overrides', t => {
  const home = mkdtempSync(join(tmpdir(), 'peekpal-cli-'))
  t.after(() => rmSync(home, { recursive: true, force: true }))
  const env = { ...process.env, HOME: home, USERPROFILE: home, CODEX_HOME: join(home, 'codex'), CLAUDE_CONFIG_DIR: join(home, 'claude') }
  for (const args of [['--history-home', 'private'], ['--history-home=private']]) {
    assert.throws(() => execFileSync(node, [join(source, 'scripts/live.mjs'), ...args], { cwd: home, env, stdio: 'pipe' }),
      error => error.status === 2 && /Choose plane/.test(error.stderr) && !/history-home/.test(error.stderr))
  }
})

test('one window per project: launched, reused, switched and replaced', { ...mac, timeout: 60000 }, async t => {
  const { home, project, cache, dir, log, pid, launch } = setup(t)
  // Two at once open one window.
  const both = await Promise.all([launch(), launch(['living', 'type'])])
  for (const { code, err } of both) assert.equal(code, 0, err)
  assert.ok(both.some(({ out }) => out === `PeekPal watching ${project} · 2 eligible sessions · live-type · Ollama off\n`), JSON.stringify(both))
  const copies = join(home, 'Library/Caches/PeekPal/apps')
  const builds = readdirSync(copies)
  assert.equal(builds.length, 1)
  const first = pid()
  assert.match((await launch(['plan'])).out, / · plane · /)
  assert.match((await launch()).out, / · plane · /)
  const linked = join(home, 'link')
  symlinkSync(project, linked)
  assert.match((await launch(['kart', '--ollama'], { cwd: linked })).err, /Check Ollama/)
  assert.equal(pid(), first)
  assert.equal(readdirSync(cache).length, 1)
  assert.equal(log().match(/^viewer/gm).length, 1)
  const args = readFileSync(join(home, 'args'), 'utf8')
  for (const arg of ['--project=' + project, '--codex-home=' + join(home, '.codex'), '--claude-home=' + join(home, '.claude'),
    '--voice-home=' + join(home, '.local/share/peekpal'), '--history-home=' + join(home, '.peekpal'), '--messages=auto', '--ollama=off']) assert.ok(args.includes(arg + '\n'), arg)
  // A closed window is replaced, without another import.
  process.kill(first)
  assert.match((await launch(['kart'], { env: { PEEKPAL_SHOW_MESSAGES: '0' } })).out, / · kart · /)
  assert.notEqual(pid(), first)
  assert.match(readFileSync(join(home, 'args'), 'utf8'), /--messages=off/)
  assert.deepEqual(readdirSync(copies), builds)
  assert.doesNotMatch(readFileSync(join(home, 'args'), 'utf8'), /--import/)
  assert.deepEqual(readdirSync(dir()).filter(name => /^build|request/.test(name)), [])
})

test('another Claude home gets its own window', { ...mac, timeout: 60000 }, async t => {
  const { home, cache, launch } = setup(t)
  const launches = await Promise.all([launch(), launch([], { env: { CLAUDE_CONFIG_DIR: join(home, 'other claude') } })])
  for (const result of launches) assert.equal(result.code, 0, result.err)
  assert.equal(readdirSync(join(home, 'Library/Caches/PeekPal/apps')).length, 1)
  const windows = readdirSync(cache)
  assert.equal(windows.length, 2)
  const ids = [...readFileSync(join(home, 'args'), 'utf8').matchAll(/^--window-id=(.+)$/gm)].map(match => match[1])
  assert.deepEqual(ids.sort(), windows.sort())
  for (const name of readdirSync(cache)) process.kill(Number(/^viewer (\d+)/m.exec(readFileSync(join(cache, name, 'peekpal.log'), 'utf8'))[1]))
})

test('problems are reported, and nothing half done is kept', { ...mac, timeout: 60000 }, async t => {
  const { home, bundle, dir, pid, launch } = setup(t)
  const scene = join(bundle, 'kart/kit/race.scn')
  rmSync(scene)
  for (const { code, err } of await Promise.all([launch(), launch()])) {
    assert.equal(code, 1)
    assert.match(err, /Incomplete PeekPal installation.*race.scn/)
  }
  assert.throws(() => readdirSync(join(home, 'Library/Caches/PeekPal/apps')), { code: 'ENOENT' })
  assert.deepEqual(readdirSync(dir()).sort(), ['launch.lock'])
  cpSync(join(source, 'kart/kit/race.scn'), scene)
  const blockedLog = join(dir(), 'peekpal.log')
  mkdirSync(blockedLog)
  assert.match((await launch()).err, /Could not replace the last log/)
  const root = join(home, 'Library/Caches/PeekPal/apps')
  assert.deepEqual(readdirSync(join(root, readdirSync(root)[0], '.peekpal-viewers')), [])
  rmSync(blockedLog, { recursive: true })
  for (const [state, code, message] of [['mixed 0', 1, /two Codex accounts/], ['unavailable 0', 1, /Cannot read/], ['mixed 3', 0, /Codex is paused[^]* 3 eligible/]]) {
    writeFileSync(join(home, 'state'), state)
    const result = await launch()
    assert.equal(result.code, code)
    assert.match(result.out + result.err, message)
    process.kill(pid())
  }
  assert.equal((await launch(['boat'])).code, 2)
  assert.equal((await launch(['kart', 'plane'])).code, 2)
  rmSync(join(home, '.codex'), { recursive: true })
  assert.match((await launch()).err, /Found neither/)
})

test('independent workspaces share a complete copy that outlives npm cleanup and upgrades', async t => {
  const home = mkdtempSync(join(tmpdir(), 'peekpal copies '))
  t.after(() => rmSync(home, { recursive: true, force: true, maxRetries: 5 }))
  const app = join(home, 'npm', 'app'), cache = join(home, 'apps')
  install(app)
  mkdirSync(join(app, '.godot'))
  writeFileSync(join(app, '.godot', 'local'), 'editor')
  const publish = `import { cleanViewerCopies, viewerCopy } from ${JSON.stringify(new URL('../app/scripts/viewer-copy.mjs', import.meta.url))};
    console.log(viewerCopy(process.argv[1], process.argv[2]).path)`
  const [first, second] = await Promise.all(['one', 'two'].map(async name => {
    const cwd = join(home, name)
    mkdirSync(cwd)
    const { stdout } = await promisify(execFile)(node, ['--input-type=module', '-e', publish, app, cache], { cwd })
    return stdout.trim()
  }))
  assert.equal(first, second)
  assert.equal(readdirSync(cache).length, 1)
  assert.ok(!readdirSync(first).includes('.godot'))
  const files = ['common/iphone/advertise.mjs', 'scripts/voice_server.py', 'scripts/pronunciations.txt',
    'scripts/qwen_windows.py', 'scripts/qwen_openvino.py', 'kart/kit/race.scn', 'voyage/nebula1.jpg']
  const original = files.map(file => readFileSync(join(app, file)))
  writeFileSync(join(app, 'scripts/pronunciations.txt'), 'updated')
  const next = viewerCopy(app, cache).path
  assert.notEqual(first, next)
  rmSync(join(home, 'npm'), { recursive: true })
  assert.equal(readFileSync(join(next, 'scripts/pronunciations.txt'), 'utf8'), 'updated')
  for (const [i, file] of files.entries()) assert.deepEqual(readFileSync(join(first, file)), original[i])
  const { announcement } = await import(pathToFileURL(join(first, files[0])))
  assert.ok(announcement('127.0.0.1', 'a'.repeat(16)).length)
})

test('a delayed viewer owns its reservation even if another PID appears in the workspace log', { ...mac, timeout: 45000 }, async t => {
  const { home, bundle, dir, launch } = setup(t)
  const root = join(home, 'Library/Caches/PeekPal/apps')
  const hold = join(home, 'hold')
  writeFileSync(hold, '')
  const started = launch()
  try {
    for (let i = 0; i < 200 && !existsSync(join(home, 'waiting')); i++)
      await new Promise(resolve => setTimeout(resolve, 50))
    const waiting = Number(readFileSync(join(home, 'waiting'), 'utf8'))
    const path = join(root, readdirSync(root)[0])
    const pins = join(path, '.peekpal-viewers')
    const [token] = readdirSync(pins)
    assert.match(token, /^[a-f0-9]{32}$/)
    const retry = viewerCopy(bundle, root)
    assert.equal(retry.path, path)
    const old = new Date(Date.now() - 10 * 86400000)
    utimesSync(path, old, old)
    // Two other builds make the delayed one old enough for collection.
    writeFileSync(join(bundle, 'main.tscn'), 'previous')
    viewerCopy(bundle, root)
    writeFileSync(join(bundle, 'main.tscn'), 'current')
    const current = viewerCopy(bundle, root)
    cleanViewerCopies(current.path)
    assert.ok(existsSync(join(pins, token)))
    rmSync(hold)
    const result = await started
    assert.equal(result.code, 0, result.err)
    assert.match(readFileSync(join(dir(), 'peekpal.log'), 'utf8'), new RegExp('viewer ' + waiting))
    assert.ok(existsSync(join(pins, token + '.' + waiting)))
    assert.ok(existsSync(join(pins, retry.token)))
  } finally {
    rmSync(hold, { force: true })
    await started
  }
})
