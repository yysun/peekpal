// The pairing window beside a viewer that stays usable, and a phone that pairs with one tap. Headless, without Wi-Fi.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { copyFileSync, cpSync, readFileSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:net'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot, install } from './app.js'

test('the viewer stays usable while the iPhone pairs with one tap', { skip: process.platform !== 'darwin', timeout: 90000 }, async t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app')
  install(app)
  const phone = join(import.meta.dirname, '../experiments/iphone'), link = join(app, 'common/iphone/link.gd')
  copyFileSync(join(phone, 'phone.gd'), join(app, 'phone.gd'))
  cpSync(join(phone, 'fonts'), join(app, 'fonts'), { recursive: true })
  const port = await new Promise(done => { const free = createServer().listen(0, '127.0.0.1', () => { const { port } = free.address(); free.close(() => done(port)) }) })
  // The restarted listener is reachable before its Bonjour name is advertised.
  writeFileSync(link, readFileSync(link, 'utf8').replace('47631', port).replace('peekpal-plane.local', `peekpal-test-${port}.local`))
  // Stay off the network: a listener on loopback and no Bonjour.
  const mac = join(app, 'common/iphone/mac.gd'), source = readFileSync(mac, 'utf8')
  const local = source.replace('var ip := ""', 'var ip := "127.0.0.1"').replace('"en0"', '"none"')
    .replace('/usr/bin/dns-sd -P PeekPal _peekpal._tcp local "$1" "$2" "$3"', '/bin/sleep 60')
  assert.ok(local.includes('"none"') && !local.includes('dns-sd'))
  writeFileSync(mac, local)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const { stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'pairing_test.gd'), '--',
    ...fixtureArgs(env), '--project=' + project, '--view=plane'], { env, encoding: 'utf8', timeout: 45000 })
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:|can't grab focus/)
  t.diagnostic(stdout.split('\n').find(line => line.startsWith('Automatic reconnect')))
  assert.match(stdout, /^pairing window passed$/m, stdout + stderr)
})
