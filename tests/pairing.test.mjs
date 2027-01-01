// The pairing window beside a viewer that stays usable, and a phone that pairs with one tap. Headless, without Wi-Fi.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawn, spawnSync } from 'node:child_process'
import { copyFileSync, cpSync, readFileSync, writeFileSync } from 'node:fs'
import { createSocket } from 'node:dgram'
import { once } from 'node:events'
import { createServer } from 'node:net'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'
import { announcement, asks } from '../app/common/iphone/advertise.mjs'

test('Windows advertises only public DNS-SD records for its viewer', () => {
  const id = '0123456789abcdef', packet = announcement('192.168.1.10', id)
  const query = Buffer.from('000000000001000000000000085f7065656b70616c045f746370056c6f63616c00000c0001', 'hex')
  assert.ok(asks(query, id))
  assert.ok(!asks(packet, id) && !asks(query.subarray(0, 17), id))
  assert.equal(packet.readUInt16BE(6), 4)
  assert.ok(packet.includes('Windows-' + id) && packet.includes('peekpal-' + id))
  assert.deepEqual([...packet.subarray(-4)], [192,168,1,10])
})

test('Windows answers Bonjour on loopback and withdraws on viewer exit', { skip: process.platform !== 'win32', timeout: 15000 }, async t => {
  const socket = createSocket({ type: 'udp4', reuseAddr: true }), group = '224.0.0.251'
  const ip = '127.0.0.1', id = '12345678abcdeffa'
  socket.bind(5353)
  await once(socket, 'listening')
  t.after(() => socket.close())
  socket.addMembership(group, ip)
  socket.setMulticastInterface(ip)
  socket.setMulticastLoopback(true)
  const child = spawn(process.execPath, [join(import.meta.dirname, '../app/common/iphone/advertise.mjs'), ip, id], { windowsHide: true })
  const exit = once(child, 'exit')
  t.after(async () => { if (child.exitCode === null) child.kill(); await exit })
  const receive = ttl => new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(Error('No loopback advertisement')), 4500)
    const read = (data, peer) => {
      if (peer.address !== ip || !data.equals(announcement(ip, id, ttl))) return
      clearTimeout(timer)
      socket.off('message', read)
      resolve()
    }
    socket.on('message', read)
  })
  await receive(120)
  await new Promise(done => setTimeout(done, 1600))
  const answer = receive(120)
  socket.send(Buffer.from('000000000001000000000000085f7065656b70616c045f746370056c6f63616c00000c0001', 'hex'), 5353, group)
  await answer
  const goodbye = receive(0)
  child.stdin.end()
  await goodbye
  assert.equal((await exit)[0], 0)
})

test('the viewer stays usable while the iPhone pairs with one tap', { skip: !['darwin','win32'].includes(process.platform), timeout: 90000 }, async t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app')
  env.APPDATA = home
  installForTest(app, env)
  const phone = join(import.meta.dirname, '../experiments/iphone'), link = join(app, 'common/iphone/link.gd')
  copyFileSync(join(phone, 'phone.gd'), join(app, 'phone.gd'))
  cpSync(join(phone, 'fonts'), join(app, 'fonts'), { recursive: true })
  const port = await new Promise(done => { const free = createServer().listen(0, '127.0.0.1', () => { const { port } = free.address(); free.close(() => done(port)) }) })
  // The restarted listener is reachable before its Bonjour name is advertised.
  const cert = await new Promise(done => { const free = createServer().listen(0, '127.0.0.1', () => { const { port } = free.address(); free.close(() => done(port)) }) })
  writeFileSync(link, readFileSync(link, 'utf8').replace('47630', cert).replace('47631', port).replace('peekpal-plane.local', `peekpal-test-${port}.local`))
  // Route a second synthetic Bonjour address to another real loopback TLS listener.
  writeFileSync(link, readFileSync(link, 'utf8').replace('[ip,PORT,path]',
    '[("127.0.0.1" if ip == "10.0.0.12" else ip),(int(OS.get_environment("SECOND_PORT")) if ip == "10.0.0.12" else PORT),path]'))
  // Stay off the LAN. Exercise the real Windows helper on loopback only.
  const mac = join(app, 'common/iphone/mac.gd'), source = readFileSync(mac, 'utf8')
  let local = source.replace(/func lan_address[\s\S]*?func advertise\(/, `func lan_address() -> String:
	return "127.0.0.1"
func advertise(`)
  if (process.platform !== 'win32') {
    local = local.replace(/func advertise[\s\S]*?func listen\(\)/, `func advertise(_ip: String) -> Dictionary:
	return {"pid":OS.get_process_id()}
func listen()`)
    assert.ok(!local.includes('dns-sd'))
  }
  assert.ok(local.includes('return "127.0.0.1"'))
  writeFileSync(mac, local)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe', timeout: 60000 })
  const { stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'pairing_test.gd'), '--',
    ...fixtureArgs(env), '--project=' + slashes(project), '--view=plane'], { env, encoding: 'utf8', timeout: 65000 })
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:|can't grab focus/, stdout + stderr)
  t.diagnostic(stdout.split('\n').find(line => line.startsWith('Automatic reconnect')))
  assert.match(stdout, /^Two Wi-Fi mirrors passed$/m, stdout + stderr)
  assert.match(stdout, /^Saved computers passed$/m, stdout + stderr)
  assert.match(stdout, /^pairing window passed$/m, stdout + stderr)
})
