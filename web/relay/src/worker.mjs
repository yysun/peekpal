import { lifetime, packet } from './schema.mjs'

const headers = { 'Cache-Control': 'private, no-store' }
const reply = (status, data = null) => Response.json(data, { status, headers })

// The private Sites gateway authenticates viewers and consumes service credentials.
// Never accept writes from a browser, even from the signed-in viewer.
export async function flight(request, db, now = Date.now()) {
  if (request.method === 'GET') {
    const row = await db
      .prepare('SELECT * FROM flight WHERE id=1 AND received>?')
      .bind(now - lifetime)
      .first()
    if (!row || row.snapshot === 'null') return reply(200)
    const snapshot = JSON.parse(row.snapshot)
    // Older tabs validate exact field names. Keep their feed working until reload.
    const version = new URL(request.url).searchParams.get('events')
    if (version !== '4' && snapshot.story) delete snapshot.story.turn
    if (!['3', '4'].includes(version)) delete snapshot.story
    if (!['2', '3', '4'].includes(version)) delete snapshot.flight
    if (!['1', '2', '3', '4'].includes(version)) {
      delete snapshot.codex.events
      delete snapshot.claude.events
    }
    return reply(200, { run: row.run, seq: row.seq, snapshot })
  }
  if (request.method !== 'POST') return reply(405)
  if (
    request.headers.has('Origin') ||
    request.headers.has('oai-authenticated-user-id') ||
    request.headers.has('Sec-Fetch-Site')
  )
    return reply(403)
  if (
    request.headers.get('Content-Type') !== 'application/json' ||
    !(Number(request.headers.get('Content-Length')) > 0 && Number(request.headers.get('Content-Length')) <= 65536)
  )
    return reply(400)
  const input = await request.json().catch(() => null)
  // A newer Mac can advertise voice availability. This viewer never requests
  // audio. Drop only the known status fields, and reject any audio payload.
  const voice = input?.snapshot?.voice
  if (
    voice &&
    Object.keys(voice).length === 2 &&
    ['ready', 'off', 'system', 'muted', 'listening'].includes(voice.state) &&
    Number.isInteger(voice.volume) &&
    voice.volume >= 0 &&
    voice.volume <= 100
  )
    delete input.snapshot.voice
  if (!packet(input)) return reply(400)
  const { run, seq, snapshot } = input
  // Clear the payload but retain its sequence for the lease. An old request
  // cannot resurrect the flight. A different run can claim a cleared slot.
  // Old clients can clear at their last sequence without incrementing it.
  const result = await db
    .prepare(
      `INSERT INTO flight VALUES(1,?,?,?,?)
    ON CONFLICT(id) DO UPDATE SET run=excluded.run,seq=excluded.seq,
    received=excluded.received,snapshot=excluded.snapshot
    WHERE flight.received<=?
       OR (flight.run=excluded.run AND (flight.seq<excluded.seq OR
          (flight.seq=excluded.seq AND excluded.snapshot='null' AND flight.snapshot!='null')))
       OR (flight.run!=excluded.run AND flight.snapshot='null' AND excluded.snapshot!='null')`,
    )
    .bind(run, seq, now, JSON.stringify(snapshot), now - lifetime)
    .run()
  return reply(result.meta.changes ? 200 : 409)
}

// Worker requests may run in different isolates. D1 holds the single source of
// truth. Bound each subscription and let the viewer renew at the current cursor.
function stream(request, db) {
  const url = new URL(request.url)
  const origin = request.headers.get('Origin')
  if (origin && origin !== url.origin) return reply(403)
  if (request.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return reply(426)
  const [client, server] = Object.values(new WebSocketPair())
  server.accept()
  const read = new Request(url.origin + '/api/flight?events=4')
  let timer,
    last,
    reads = 0
  const stop = () => clearTimeout(timer)
  server.addEventListener('close', stop)
  server.addEventListener('error', stop)
  server.addEventListener('message', () => server.close(1008, 'Read only'))
  async function next() {
    try {
      if (server.readyState !== 1) return
      const value = await (await flight(read, db)).text()
      if (value !== last || reads % 6 === 0) server.send(value)
      last = value
      if (++reads >= 40) return server.close(1000, 'Renew')
      timer = setTimeout(next, value === 'null' ? 2000 : 750)
    } catch {
      server.close(1011, 'Reconnect')
    }
  }
  next()
  return new Response(null, { status: 101, webSocket: client })
}

export default {
  async fetch(request, env) {
    const path = new URL(request.url).pathname
    if (path === '/api/stream') return stream(request, env.DB)
    if (path === '/api/flight') {
      // Sites authenticates the reader before dispatch. Only the Mac has
      // the additional publishing key. A missing verifier must fail closed.
      if (request.method !== 'POST') return flight(request, env.DB)
      const key = request.headers.get('X-PeekPal-Publisher')
      if (!key || !/^[a-f0-9]{64}$/.test(key)) return reply(403)
      const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(key))
      const digest = Array.from(new Uint8Array(bytes), b => b.toString(16).padStart(2, '0')).join('')
      if (digest !== env.PEEKPAL_PUBLISHER_SHA256) return reply(403)
      const response = await flight(request, env.DB)
      if (response.ok) response.headers.set('X-PeekPal-Write-Guard', '1')
      return response
    }
    if (path !== '/') return reply(404)
    return new Response(PLANE_HTML, { headers: { ...headers, 'Content-Type': 'text/html; charset=utf-8' } })
  },
}
