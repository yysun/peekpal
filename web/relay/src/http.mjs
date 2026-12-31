// Native publishers and read-only browser sessions share one relay origin.
import { createServer } from 'node:http'
import { createHash } from 'node:crypto'
import { once } from 'node:events'
import { readFile } from 'node:fs/promises'
import { readFileSync } from 'node:fs'
import { resolve } from 'node:path'
import { WebSocketServer, WebSocket } from 'ws'
import { openStore, sessionSeconds } from './store.mjs'
import { forPage } from './schema.mjs'
import { flight, publisherSocket, notification, sendUpdate, installTypes, maxUpload, trackPath } from './worker.mjs'

const read = (name) => readFileSync(new URL('../public/' + name, import.meta.url), 'utf8')
const local = '127.0.0.1'
export const defaults = {
  file: resolve(process.env.PEEKPAL_DB || 'data/peekpal.sqlite'),
  host: process.env.HOST || local,
  port: Number(process.env.PORT ?? 8787),
  origin: process.env.PEEKPAL_ORIGIN,
}
const latest = new Request('https://relay.invalid/api/flight?events=4')
const withActivity = new Request(latest.url + '&activity=3')
// What each kind of page understands. Pages from before a change keep their stream until they reload.
const streams = { '/api/stream': '0', '/api/stream?activity=1': '1', '/api/stream?activity=2': '2', '/api/stream?activity=3': '3' }
const notices = '/api/stream?activity=3&notify=1'
const withOriginal = new Request(latest.url + '&activity=4')
const soundRead = new Request('https://relay.invalid/api/flight?events=5&activity=4', {
  headers: { 'X-PeekPal-Voice': '0.0' },
})
const reject = (status) => {
  throw Object.assign(new Error(), { status })
}

async function body(req, limit) {
  if (Number(req.headers['content-length']) > limit) reject(413)
  const chunks = []
  let size = 0
  for await (const chunk of req) {
    if ((size += chunk.length) > limit) reject(413)
    chunks.push(chunk)
  }
  return Buffer.concat(chunks)
}

export async function start(options = {}) {
  const { file, host, port, origin: publicOrigin } = { ...defaults, ...options }
  if (publicOrigin) {
    const url = new URL(publicOrigin)
    if (url.protocol !== 'https:' || url.origin !== publicOrigin)
      throw Error('PEEKPAL_ORIGIN must be an HTTPS origin without a path or trailing slash')
  } else if (host !== local) throw Error('Set PEEKPAL_ORIGIN behind your HTTPS proxy before binding externally')
  const html = read('plane.html')
  if (!html.includes('data-relay-stream'))
    throw Error('Rebuild the live viewer with npm --prefix web/viewer run build:live from the repository root')
  const pair = read('pair.html')
  const db = openStore(file)
  const ws = new WebSocketServer({ noServer: true, maxPayload: 1024, perMessageDeflate: false })
  const publishers = new WebSocketServer({ noServer: true, maxPayload: 1024, perMessageDeflate: false })
  const cookie = publicOrigin ? '__Host-peekpal' : 'peekpal'
  const session = (req) =>
    req.headers.cookie
      ?.split(/; */)
      .find((entry) => entry.startsWith(cookie + '='))
      ?.slice(cookie.length + 1)
  let origin, authority, page
  let previous
  const sent = {}
  // A phone grant is replaced on every accepted publish. It never grants
  // access to the browser session, the publisher endpoint or a future run.
  let phoneGrant
  function nativeGrant(req) {
    const key = /^PeekPalRead ([a-f0-9]{64})$/.exec(req.headers.authorization)?.[1]
    if (!key || req.headers.origin || req.headers['sec-fetch-site'] || !phoneGrant) return
    if (createHash('sha256').update(key).digest('hex') !== phoneGrant.digest) return
    if (db.isPublisher(phoneGrant.publisher)) return phoneGrant
  }
  function authorized(client) {
    if (!client.grant) return db.viewer(client.session)
    return client.grant.digest === phoneGrant?.digest && client.grant.lease === phoneGrant.lease &&
      client.grant.publisher === phoneGrant.publisher && db.isPublisher(phoneGrant.publisher)
  }
  async function notify(client) {
    if (client.readyState !== WebSocket.OPEN) return
    if (!authorized(client)) return client.close(1008)
    const data = await notification(client.sound ? soundRead : withOriginal, db)
    if (!client.original && data.event?.snapshot?.story) delete data.event.snapshot.story.original
    if (client.readyState !== WebSocket.OPEN) return
    if (!authorized(client)) return client.close(1008)
    if (client.grant && data.event &&
        (data.event.run !== phoneGrant.run || data.event.seq !== phoneGrant.seq)) return
    sendUpdate(client, client.delivery, data)
  }
  function send(client) {
    if (client.readyState !== WebSocket.OPEN) return
    if (!db.viewer(client.session)) return client.close(1008)
    if (client.bufferedAmount > 128 * 1024) return client.terminate()
    client.send(sent[client.wants])
  }
  // Re-read after writes so rejected, obsolete and foreign clears never reach viewers.
  async function broadcast() {
    const value = await (await flight(withActivity, db, Date.now(), false)).text()
    for (const client of ws.clients) if (client.notify) await notify(client)
    if (value === previous) return
    previous = value
    const now = JSON.parse(value)
    for (const wants of Object.values(streams))
      sent[wants] = JSON.stringify(now && { ...now, snapshot: forPage(now.snapshot, wants) })
    for (const client of ws.clients) if (!client.notify) send(client)
  }
  async function handle(req, res) {
    res.setHeader('Cache-Control', 'private, no-store')
    res.setHeader('X-Content-Type-Options', 'nosniff')
    res.setHeader('Referrer-Policy', 'same-origin')
    res.setHeader('Content-Security-Policy', "frame-ancestors 'none'; base-uri 'none'; form-action 'self'")
    if (req.headers.host !== authority) reject(421)
    const path = req.url.split('?')[0]
    const view = () => db.viewer(session(req))
    if (path === '/' && req.method === 'GET') {
      res.setHeader('Content-Type', 'text/html; charset=utf-8')
      return res.end(view() ? page : pair.replace('<!-- error -->', ''))
    }
    if (path === '/pair' && req.method === 'POST') {
      if (req.headers.origin !== origin) reject(403)
      if (req.headers['content-type']?.split(';')[0] !== 'application/x-www-form-urlencoded') reject(415)
      const code = new URLSearchParams((await body(req, 256)).toString()).get('code')
      const viewer = code && db.accept(code)
      if (!viewer) {
        res.writeHead(403, { 'Content-Type': 'text/html; charset=utf-8' })
        return res.end(pair.replace('<!-- error -->', 'Invalid or expired code. Choose Pair browser on the computer for a new code.'))
      }
      res.writeHead(303, {
        Location: '/',
        'Set-Cookie':
          cookie +
          '=' +
          viewer +
          '; Path=/; HttpOnly; SameSite=Lax; Max-Age=' +
          sessionSeconds +
          (publicOrigin ? '; Secure' : ''),
      })
      return res.end()
    }
    if (req.method === 'GET' && Object.hasOwn(installTypes, path)) {
      if (!view()) reject(401)
      const bytes = await readFile(new URL('../public' + path, import.meta.url))
      res.setHeader('Content-Type', installTypes[path])
      return res.end(bytes)
    }
    const track = trackPath.exec(path)
    if (track && req.method === 'GET') {
      if (!view()) reject(401)
      const bytes = await readFile(new URL('../public/music/' + track[1] + '.mp3', import.meta.url))
      res.setHeader('Content-Type', 'audio/mpeg')
      return res.end(bytes)
    }
    if (['/api/publisher/request', '/api/publisher/claim', '/api/publisher/pair'].includes(req.url)) {
      if (req.method !== 'POST') reject(405)
      if ('origin' in req.headers || 'sec-fetch-site' in req.headers || 'cookie' in req.headers) reject(403)
      res.setHeader('Content-Type', 'text/plain')
      if (path.endsWith('/request')) {
        const hash = (await body(req, 64)).toString()
        if (!/^[a-f0-9]{64}$/.test(hash)) reject(400)
        const code = db.requestPublisher(hash)
        if (!code) reject(429)
        return res.end(code)
      }
      const key = /^Bearer ([a-f0-9]{64})$/.exec(req.headers.authorization)?.[1]
      if (!key) reject(401)
      if (path.endsWith('/pair')) {
        const code = db.invite(key)
        if (!code) reject(401)
        return res.end(code)
      }
      const status = db.claim(key)
      if (status === 200) await broadcast() // drop the previous workspace before another viewer joins
      res.writeHead(status)
      return res.end(status === 200 ? 'approved' : '')
    }
    if (path === '/api/stream' && req.method === 'GET') reject(view() || nativeGrant(req) ? 426 : 401)
    if (path !== '/api/flight') reject(404)
    let token
    if (req.method === 'GET') {
      if (!view()) {
        const readKey = /^PeekPalRead ([a-f0-9]{64})$/.exec(req.headers.authorization)?.[1]
        if (!phoneGrant || !readKey || req.headers.origin || req.headers['sec-fetch-site']) reject(401)
        if (createHash('sha256').update(readKey).digest('hex') !== phoneGrant.digest) reject(401)
        const grant = phoneGrant
        // A phone may renew the same short voice lease as a paired browser.
        // Only forward its cursor. Never pass the grant or caller-supplied URLs.
        const cursor = req.headers['x-peekpal-voice']
        const wantsVoice = req.url === '/api/flight?events=5' && /^\d{1,9}\.\d{1,9}$/.test(cursor)
        if (!db.isPublisher(grant.publisher)) reject(401)
        const key = req.headers['x-peekpal-changes']
        if (key) {
          if (!key.startsWith(grant.run + '.')) reject(401)
          const response = await flight(new Request('https://relay.invalid/api/flight', { headers: { 'X-PeekPal-Changes': key } }), db)
          if (grant !== phoneGrant) reject(401)
          res.writeHead(response.status, { 'Content-Type': 'application/json' })
          return res.end(await response.text())
        }
        const read = wantsVoice
          ? new Request('https://relay.invalid/api/flight?events=5', { headers: { 'X-PeekPal-Voice': cursor } })
          : latest
        const packet = await (await flight(read, db)).json()
        if (grant !== phoneGrant) reject(401)
        if (packet === null) {
          // An expired feed is empty, but replacing the publisher revokes the grant.
          if (!db.isPublisher(grant.publisher)) reject(401)
        } else if (packet.run !== grant.run || packet.seq !== grant.seq) reject(401)
        res.setHeader('Content-Type', 'application/json')
        return res.end(JSON.stringify(packet))
      }
    } else if (req.method === 'POST') {
      token = /^Bearer ([a-f0-9]{64})$/.exec(req.headers.authorization)?.[1]
      if (!db.canPublish(token)) reject(401)
      if (req.headers.origin || req.headers['sec-fetch-site']) reject(403)
    } else reject(405)
    const input = req.method === 'POST' ? await body(req, maxUpload) : undefined
    // A publisher can be revoked while a slow upload is still arriving.
    if (input && !db.canPublish(token)) reject(401)
    const request = new Request(origin + req.url, { method: req.method, headers: req.headers, body: input })
    const response = await flight(request, db)
    if (input && response.ok && JSON.parse(input).snapshot !== undefined) {
      const project = response.headers.get('X-PeekPal-Project')
      if (project) res.setHeader('X-PeekPal-Project',project)
      const requestId = response.headers.get('X-PeekPal-Changes')
      if (requestId) res.setHeader('X-PeekPal-Changes', requestId)
      res.setHeader('X-PeekPal-Kind', '1')
      res.setHeader('X-PeekPal-Original', '1')
      res.setHeader('X-PeekPal-Activity', '1')
      res.setHeader('X-PeekPal-Status', '2')
      const digest = req.headers['x-peekpal-phone']
      const { run, seq, snapshot } = JSON.parse(input)
      phoneGrant = snapshot && /^[a-f0-9]{64}$/.test(digest)
        ? { lease: run, run: project || run, seq, digest, publisher: createHash('sha256').update(token).digest('hex') }
        : undefined
      await broadcast()
    }
    res.writeHead(response.status, { 'Content-Type': 'application/json' })
    res.end(await response.text())
  }
  const server = createServer({ requestTimeout: 10000, headersTimeout: 10000 }, (req, res) => {
    handle(req, res).catch((error) => {
      if (!res.headersSent) res.writeHead(error.status || 500)
      res.end()
    })
  })
  server.on('upgrade', (req, socket, head) => {
    if (req.url === '/api/publisher') {
      const token = /^Bearer ([a-f0-9]{64})$/.exec(req.headers.authorization)?.[1]
      const run = req.headers['x-peekpal-run'], project = req.headers['x-peekpal-project']
      if (req.headers.host !== authority || req.headers.origin || req.headers['sec-fetch-site'] ||
          !db.canPublish(token) || publishers.clients.size >= 16 ||
          ![run,project].every(value => /^[a-f0-9]{32}$/.test(value)))
        return socket.end('HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n')
      const digest = createHash('sha256').update(token).digest('hex')
      return publishers.handleUpgrade(req, socket, head, client => {
        client.on('error', () => client.terminate())
        publisherSocket(client, db, run, project, () => db.isPublisher(digest))
      })
    }
    const path = req.url.replace('/api/stream?activity=4&notify=1', notices)
    const binary = path === notices + '&voice=2'
    const sound = binary || path === notices + '&voice=1'
    const modern = sound || path === notices
    const grant = modern && nativeGrant(req)
    if (
      (!modern && !Object.hasOwn(streams, req.url)) ||
      req.headers.host !== authority ||
      (!grant && (req.headers.origin !== origin || !db.viewer(session(req)))) ||
      ws.clients.size >= 64
    ) {
      return socket.end('HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n')
    }
    ws.handleUpgrade(req, socket, head, (client) => {
      client.notify = modern
      client.original = path !== req.url || req.headers['x-peekpal-original'] === '1'
      client.grant = grant
      client.sound = sound
      client.delivery = { notify: modern, binary }
      client.session = session(req)
      client.wants = streams[req.url]
      client.alive = true
      client.on('error', () => client.terminate())
      client.on('pong', () => {
        client.alive = true
      })
      client.on('message', () => client.close(1008))
      // Supply the baseline immediately, including null when no publisher is active.
      if (modern) notify(client).catch(() => client.terminate())
      else send(client)
    })
  })
  db.expire()
  await broadcast()
  server.listen(port, host)
  try {
    await once(server, 'listening')
  } catch (error) {
    db.close()
    throw error
  }
  origin = publicOrigin || 'http://' + local + ':' + server.address().port
  authority = new URL(origin).host
  const stream = origin.replace(/^http/, 'ws')
  page = html
    .replace('<html lang="en">', '<html lang="en" data-relay-stream>')
    .replace("connect-src 'self';", "connect-src 'self' " + stream + ';')
  let ticks = 0
  const timer = setInterval(async () => {
    try {
      db.expire()
      await broadcast()
      const ping = ++ticks % 10 === 0
      for (const client of ws.clients) {
        if (!authorized(client)) client.close(1008)
        else if (ping && !client.alive) client.terminate()
        else if (ping) {
          client.alive = false
          client.ping()
          if (!client.notify && !JSON.parse(previous ?? 'null')?.snapshot) send(client)
        }
      }
    } catch {
      for (const client of ws.clients) client.terminate()
    }
  }, 1000)
  return {
    origin,
    close: async () => {
      clearInterval(timer)
      for (const client of ws.clients) client.terminate()
      for (const client of publishers.clients) client.terminate()
      publishers.close()
      ws.close()
      const stopped = once(server, 'close')
      server.close()
      server.closeAllConnections()
      await stopped
      db.close()
    },
  }
}
