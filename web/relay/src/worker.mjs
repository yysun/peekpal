// The Sites gateway authenticates live viewers. Share the fixed install paths with Node.
import { forPage, lifetime, packet } from './schema.mjs'

// Ordinary snapshots remain capped at 64 KiB. Only a validated five-chunk
// voice window can use the extra room (24 kHz, mono 16-bit, base64).
const eventLimit = 65536
export const maxUpload = eventLimit + 5 * 32000
export const trackPath = /^\/music\/([0-9]|1[0-9]|20)$/
export const installTypes = {
  '/manifest.webmanifest': 'application/manifest+json',
  '/plane-180.png': 'image/png',
  '/plane-192.png': 'image/png',
  '/plane-512.png': 'image/png',
}
const headers = { 'Cache-Control': 'private, no-store' }
const reply = (status, data = null) => Response.json(data, { status, headers })

// Only a real GET renews demand. A held request or disconnected phone
// must not extend the Mac's two 12-second leases on each internal check.
async function renew(db, row, snapshot, now, voice, waiting) {
  const renewBefore = now + (waiting ? 7500 : 6000)
  let watch = snapshot.watchUntil ?? 0, listen = snapshot.listenUntil ?? 0
  if (!snapshot.onChange && watch < renewBefore) {
    watch = now + 12000
    await db.prepare(
      "UPDATE flight SET snapshot=json_set(snapshot,'$.watchUntil',?) WHERE id=1 AND run=? AND snapshot!='null' AND received>? AND coalesce(json_extract(snapshot,'$.watchUntil'),0)<?",
    ).bind(watch, row.run, now - lifetime, renewBefore).run()
  }
  if (voice && (snapshot.voice || snapshot.onChange) && listen < renewBefore) {
    listen = now + 12000
    await db.prepare(
      "UPDATE flight SET snapshot=json_set(CASE WHEN json_extract(snapshot,'$.listenUntil')>? THEN snapshot ELSE json_remove(snapshot,'$.voice.line') END,'$.listenUntil',?) WHERE id=1 AND run=? AND snapshot!='null' AND (received>? OR json_extract(snapshot,'$.onChange'))",
    ).bind(now, listen, row.run, now - lifetime).run()
  }
  return snapshot.onChange ? listen : Math.min(watch, listen)
}

// Compare with the last snapshot the phone actually accepted. A new line
// or change between requests must come back on the first read.
async function readFlight(request, db, now, viewer, cursor, waitFor) {
  let deadline
  for (;;) {
    const row = await db.prepare("SELECT * FROM flight WHERE id=1 AND (received>? OR json_extract(snapshot,'$.onChange'))").bind(now - lifetime).first()
    if (!row || row.snapshot === 'null' || request.signal?.aborted) return null
    const snapshot = JSON.parse(row.snapshot)
    const quiet = snapshot.onChange && (now >= row.received + 10000 || !snapshot.ready)
    if (quiet && snapshot.ready) {
      // Retain only the cursor and live demand. Never erase a concurrent update or Stop.
      await db.prepare(
        "UPDATE flight SET snapshot=json_object('onChange',1,'listenUntil',json_extract(snapshot,'$.listenUntil')) WHERE id=1 AND run=? AND seq=? AND json_extract(snapshot,'$.onChange')",
      ).bind(row.run, row.seq).run()
    }
    // Crossing into Waiting changes the display without changing the Mac sequence.
    const position = row.run + ':' + row.seq + (quiet ? ':quiet' : '')
    const waiting = cursor && waitFor === position && snapshot.listenUntil > now &&
      (quiet || (snapshot.ready && snapshot.voice && !snapshot.voice.line))
    if (deadline === undefined && viewer) {
      const expiry = await renew(db, row, snapshot, now, cursor, waiting)
      const busy = !quiet && (snapshot.codex.active > 0 || snapshot.claude.active > 0)
      deadline = Math.min(now + (busy ? 1000 : 5000), expiry - 6000)
      if (snapshot.onChange && !quiet) deadline = Math.min(deadline, row.received + 10000)
    }
    if (!viewer || !waiting || now >= deadline) return { row, snapshot: quiet ? null : snapshot, now }
    await new Promise(resolve => setTimeout(resolve, Math.min(320, deadline - now)))
    if (request.signal?.aborted) return null
    now = Date.now()
  }
}

// The private Sites gateway authenticates viewers and consumes service credentials.
// Never accept writes from a browser, even from the signed-in viewer.
export async function flight(request, db, now = Date.now(), viewer = true, waitFor = null) {
  if (request.method === 'GET') {
    const params = new URL(request.url).searchParams
    const version = params.get('events')
    const cursor = version === '5' && /^(\d{1,9})[.](\d{1,9})$/.exec(request.headers.get('X-PeekPal-Voice'))
    const result = await readFlight(request, db, now, viewer, cursor, waitFor)
    if (!result) return reply(200)
    const { row } = result
    let { snapshot } = result
    if (!snapshot) return reply(200, { run: row.run, seq: row.seq, snapshot: null })
    delete snapshot.onChange
    now = result.now
    // A snapshot from the previous deployment can survive for one heartbeat.
    delete snapshot.voice?.volume
    delete snapshot.watchUntil
    const until = snapshot.listenUntil ?? 0
    delete snapshot.listenUntil
    // Older tabs validate exact field names. Keep their feed working until reload.
    const wants = params.get('activity')
    snapshot = forPage(snapshot, ['4', '5'].includes(version) ? wants : null)
    // A signed-in player opts in with a custom header. Only
    // the server sets the short expiry. It cannot extend the Mac's heartbeat.
    if (version === '5') {
      if (cursor && snapshot.voice) {
        const line = snapshot.voice.line
        if (line && until <= now) delete snapshot.voice.line
        else if (line && line.id === Number(cursor[1])) {
          const skip = Math.min(line.chunks.length, Math.max(0, Number(cursor[2]) - line.first))
          line.first += skip
          line.chunks = line.chunks.slice(skip)
        }
      } else if (snapshot.voice) delete snapshot.voice.line
      return reply(200, { run: row.run, seq: row.seq, snapshot })
    }
    delete snapshot.voice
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
  const length = Number(request.headers.get('Content-Length'))
  if (request.headers.get('Content-Type') !== 'application/json' || !(length > 0 && length <= maxUpload))
    return reply(400)
  const input = await request.json().catch(() => null)
  if (length > eventLimit && !input?.snapshot?.voice?.line) return reply(413)
  // Discard an older Mac's percentage before validation and storage.
  const oldLevel = input?.snapshot?.voice?.volume
  if (Number.isInteger(oldLevel) && oldLevel >= 0 && oldLevel <= 100) delete input.snapshot.voice.volume
  if (!packet(input)) return reply(400)
  if (length > eventLimit && length - input.snapshot.voice.line.chunks.reduce((n, c) => n + c.length, 0) > eventLimit)
    return reply(413)
  const { run, seq, snapshot } = input
  // Clear the payload but retain its sequence for the lease. An old request
  // cannot resurrect the flight. A different run can claim a cleared slot.
  // Old clients can clear at their last sequence without incrementing it.
  if (snapshot?.ready && request.headers.get('X-PeekPal-Events') === '1') snapshot.onChange = 1
  const raw = JSON.stringify(snapshot)
  const result = await db
    .prepare(
      `INSERT INTO flight VALUES(1,?,?,?,CASE WHEN EXISTS(
      SELECT 1 FROM flight WHERE id=1 AND run=? AND json_extract(snapshot,'$.listenUntil')>?
    ) THEN ? ELSE json_remove(?,'$.voice.line') END)
    ON CONFLICT(id) DO UPDATE SET run=excluded.run,seq=excluded.seq,
    received=excluded.received,snapshot=CASE
      WHEN excluded.snapshot='null' THEN 'null'
      WHEN flight.run=excluded.run THEN json_patch(excluded.snapshot,json_object(
        'watchUntil',json_extract(flight.snapshot,'$.watchUntil'),
        'listenUntil',CASE WHEN json_extract(flight.snapshot,'$.listenUntil')>excluded.received
          THEN json_extract(flight.snapshot,'$.listenUntil') END))
      ELSE excluded.snapshot END
    WHERE (flight.received<=? AND flight.run!=excluded.run AND excluded.snapshot!='null')
       OR (flight.run=excluded.run AND (flight.seq<excluded.seq OR
          (flight.seq=excluded.seq AND excluded.snapshot='null' AND flight.snapshot!='null')))
       OR (flight.run!=excluded.run AND flight.snapshot='null' AND excluded.snapshot!='null')
    RETURNING json_extract(snapshot,'$.listenUntil') AS until_ms, json_extract(snapshot,'$.watchUntil') AS watch_ms`,
    )
    .bind(run, seq, now, run, now, raw, raw, now - lifetime)
    .first()
  if (!result) return reply(409)
  const response = reply(200, result.until_ms ? result.until_ms - now : null)
  response.headers.set('X-PeekPal-Watch', String(Math.max(0, (result.watch_ms ?? 0) - now)))
  response.headers.set('X-PeekPal-Activity', '1')
  response.headers.set('X-PeekPal-Status', '2')
  response.headers.set('X-PeekPal-Events', '1')
  return response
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
  const wants = url.searchParams.get('activity')
  const read = new Request(url.origin + '/api/flight?events=4' + (['1', '2', '3'].includes(wants) ? '&activity=' + wants : ''))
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
      if (request.method !== 'POST')
        return flight(request, env.DB, Date.now(), true, request.headers.get('X-PeekPal-Wait'))
      const key = request.headers.get('X-PeekPal-Publisher')
      if (!key || !/^[a-f0-9]{64}$/.test(key)) return reply(403)
      const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(key))
      const digest = Array.from(new Uint8Array(bytes), b => b.toString(16).padStart(2, '0')).join('')
      if (digest !== env.PEEKPAL_PUBLISHER_SHA256) return reply(403)
      const response = await flight(request, env.DB)
      if (response.ok) response.headers.set('X-PeekPal-Write-Guard', '1')
      return response
    }
    if (request.method === 'GET' && Object.hasOwn(installTypes, path)) {
      const bytes = Uint8Array.from(atob(INSTALL_ASSETS[path]), c => c.charCodeAt(0))
      return new Response(bytes, { headers: { ...headers, 'Content-Type': installTypes[path] } })
    }
    const track = trackPath.exec(path)
    if (track && request.method === 'GET') {
      const raw = atob(MUSIC[Number(track[1])])
      const bytes = new Uint8Array(raw.length)
      for (let i = 0; i < bytes.length; i++) bytes[i] = raw.charCodeAt(i)
      return new Response(bytes, {
        headers: { 'Content-Type': 'audio/mpeg', 'Cache-Control': 'private, max-age=3600' },
      })
    }
    if (path !== '/') return reply(404)
    return new Response(PLANE_HTML, { headers: { ...headers, 'Content-Type': 'text/html; charset=utf-8' } })
  },
}
