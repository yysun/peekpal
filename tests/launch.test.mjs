// The Node launcher with a stand-in for Godot, so no window opens. windows.test.mjs opens a real one there.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { createHash } from 'node:crypto'
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, realpathSync, rmSync, symlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { download, matches, unpack } from '../app/scripts/runtime.mjs'
import { source } from './app.js'

// Set LAUNCH_NODE to try the launcher on an older Node than the tests need.
const node = process.env.LAUNCH_NODE || process.execPath
const mac = { skip: process.platform !== 'darwin' }

// It logs what the viewer logs, and answers requests until its log is gone.
const FAKE = `#!/bin/bash
root="$(cd "$(dirname "$0")/../../.." && pwd -P)"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --import) import=1 ;;
    --log-file) log=$2 ;;
    --view=*) view=\${1#*=} ;;
    --request=*) request=\${1#*=} ;;
  esac
  echo "$1" >> "$root/args"; shift
done
if [[ -n "$import" ]]; then
  echo start >> "$root/order"; sleep 0.5; echo end >> "$root/order"
  if [[ -e "$root/broken" ]]; then echo 'ERROR: broken' > "$log"; else echo fine > "$log"; fi
  exit 0
fi
printf 'viewer %s\\nview %s\\nnarrator off\\n%s\\n' $$ "\${view:-plane}" "$(cat "$root/state" 2>/dev/null || echo 'watching 2')" > "$log"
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
  for (const file of ['live.mjs', 'runtime.mjs']) cpSync(join(source, 'scripts', file), join(bundle, 'scripts', file.replace('runtime', 'real')))
  writeFileSync(join(bundle, 'project.godot'), '')
  writeFileSync(join(bundle, 'scripts/runtime.mjs'), `export * from './real.mjs'\nexport const godot = () => ${JSON.stringify(join(app, 'MacOS/Godot'))}\n`)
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
  assert.equal(readFileSync(join(home, 'order'), 'utf8'), 'start\nend\n')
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
  assert.equal(readFileSync(join(home, 'order'), 'utf8'), 'start\nend\n')
  assert.deepEqual(readdirSync(dir()).filter(name => /^build|request/.test(name)), [])
})

test('another Claude home gets its own window', { ...mac, timeout: 60000 }, async t => {
  const { home, cache, launch } = setup(t)
  assert.equal((await launch()).code, 0)
  assert.equal((await launch([], { env: { CLAUDE_CONFIG_DIR: join(home, 'other claude') } })).code, 0)
  const windows = readdirSync(cache)
  assert.equal(windows.length, 2)
  const ids = [...readFileSync(join(home, 'args'), 'utf8').matchAll(/^--window-id=(.+)$/gm)].map(match => match[1])
  assert.deepEqual(ids.sort(), windows.sort())
  for (const name of readdirSync(cache)) process.kill(Number(/^viewer (\d+)/m.exec(readFileSync(join(cache, name, 'peekpal.log'), 'utf8'))[1]))
})

test('problems are reported, and nothing half done is kept', { ...mac, timeout: 60000 }, async t => {
  const { home, dir, pid, launch } = setup(t)
  writeFileSync(join(home, 'broken'), '')
  for (const { code, err } of await Promise.all([launch(), launch()])) {
    assert.equal(code, 1)
    assert.match(err, /^Godot import failed\. See .*import\.log\n$/)
  }
  assert.equal(readFileSync(join(home, 'order'), 'utf8'), 'start\nend\nstart\nend\n')
  assert.deepEqual(readdirSync(dir()).sort(), ['import.log', 'launch.lock'])
  rmSync(join(home, 'broken'))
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

test('a failed or altered Godot download is refused', async t => {
  const home = mkdtempSync(join(tmpdir(), 'peekpal runtime ')), file = join(home, 'some file')
  t.after(() => rmSync(home, { recursive: true, force: true }))
  assert.throws(() => download('https://127.0.0.1:1/godot.zip', 'hash', file), /Could not download Godot 4\.8\. Check connectivity/)
  assert.throws(() => download('http://127.0.0.1:1/godot.zip', 'hash', file), /Could not download/)
  writeFileSync(file, 'godot')
  const hash = createHash('sha512').update('godot').digest('hex')
  assert.ok(matches(file, 'sha512', hash))
  writeFileSync(file, 'other')
  assert.ok(!matches(file, 'sha512', hash))
  assert.throws(() => unpack(file, home), /Could not unpack/)
  if (process.platform === 'darwin') {
    execFileSync('/usr/bin/ditto', ['-c', '-k', file, join(home, 'godot.zip')])
    mkdirSync(join(home, 'out'))
    unpack(join(home, 'godot.zip'), join(home, 'out'))
    assert.ok(existsSync(join(home, 'out/some file')))
  }
})
