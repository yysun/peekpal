// The Sites gateway authenticates live viewers. Share the fixed install paths with Node.
import { forPage, lifetime, packet, validChanges } from './schema.mjs'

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

// Each credential owns a separate one-row table with the same atomic write,
// cleanup, voice and Git rules. Only the Worker chooses the table.
function publisherDB(db, slot) {
  if (slot !== '1') return db
  return { prepare: sql => db.prepare(sql.replace(/\bflight\b/g, 'windows_flight')) }
}

// Older players follow one computer. Hold that choice while it is sending
// updates. An explicit Git tap must stay with the project the viewer saw.
async function selectFeed(db, now, preferred, key) {
  const rows = `SELECT '0' AS slot, run, received, snapshot FROM flight
    UNION ALL SELECT '1', run, received, snapshot FROM windows_flight`
  if (key) {
    const project = key.split('.')[0]
    const match = await db.prepare(`SELECT min(slot) AS slot FROM (${rows})
      WHERE coalesce(json_extract(snapshot,'$.project'),run)=? HAVING count(*)=1`).bind(project).first()
    return match?.slot
  }
  const current = await db.prepare(`SELECT slot FROM (${rows}) WHERE snapshot!='null'
    AND (received>? OR json_extract(snapshot,'$.onChange'))
    ORDER BY CASE WHEN slot=? AND received>? THEN 0 ELSE 1 END, received DESC, slot LIMIT 1`)
    .bind(now - lifetime, preferred ?? '', now - 10000).first()
  return current?.slot
}

// Only a viewer read or an open subscription can renew demand.
async function renew(db, row, snapshot, now, voice) {
  const renewBefore = now + 6000
  if (voice && (snapshot.voice || snapshot.onChange) && (snapshot.listenUntil ?? 0) < renewBefore) {
    const listen = now + 12000
    await db.prepare(
      "UPDATE flight SET snapshot=json_set(CASE WHEN json_extract(snapshot,'$.listenUntil')>? THEN snapshot ELSE json_remove(snapshot,'$.voice.line') END,'$.listenUntil',?) WHERE id=1 AND run=? AND snapshot!='null' AND (received>? OR json_extract(snapshot,'$.onChange'))",
    ).bind(now, listen, row.run, now - lifetime).run()
  }
}

// Keep a generated title on Sites only. With summaries off, story.text can
// itself be the original message, so don't retain unmarked plain updates.
async function readFlight(db, now, viewer, cursor, site) {
  const row = await db.prepare("SELECT * FROM flight WHERE id=1 AND (received>? OR json_extract(snapshot,'$.onChange'))").bind(now - lifetime).first()
  if (!row || row.snapshot === 'null') return null
  const snapshot = JSON.parse(row.snapshot)
  const viewerRun = snapshot.project ?? row.run
  const quiet = snapshot.onChange && (now >= row.received + 10000 || !snapshot.ready)
  if (quiet && snapshot.ready) {
    const story = snapshot.story
    const headline = site && !story?.kind && (story?.original || story?.points.length) ? story.text : null
    // Replace the entire payload, preserving concurrent voice demand. A newer
    // snapshot or Stop wins even when it arrives between the read and cleanup.
    await db.prepare(
      `UPDATE flight SET snapshot=json_patch(json_patch(json_object('onChange',1,'listenUntil',json_extract(snapshot,'$.listenUntil')),
        json_object('project',json_extract(snapshot,'$.project'),'git',CASE WHEN json_extract(snapshot,'$.git.expires')>?
        THEN json_extract(snapshot,'$.git') END)),json_object('headline',?)) WHERE id=1 AND run=? AND seq=? AND json_extract(snapshot,'$.onChange')`,
    ).bind(now, headline, row.run, row.seq).run()
    snapshot.headline = headline
  }
  if (snapshot.git?.expires <= now) {
    await db.prepare("UPDATE flight SET snapshot=json_remove(snapshot,'$.git') WHERE id=1 AND run=? AND json_extract(snapshot,'$.git.expires')<=?")
      .bind(row.run, now).run()
  }
  if (quiet && snapshot.headline) site?.onHeadline?.(snapshot.headline)
  if (viewer) await renew(db, row, snapshot, now, cursor)
  return { row, viewerRun, snapshot: quiet ? null : snapshot }
}

// Project IDs change on reset even when the desktop keeps its publishing lease.
// Repeated viewer reads must never enqueue a stale tap on the new checkout.
async function changes(db, key, now) {
  const match = /^([a-f0-9]{32})[.]([a-f0-9]{32})$/.exec(key)
  if (!match) return reply(400)
  const [, project, id] = match
  const current = `id=1 AND (json_extract(snapshot,'$.project')=? OR
    (json_extract(snapshot,'$.project') IS NULL AND run=? AND json_extract(snapshot,'$.ready') AND received>?))`
  const args = [project, project, now - 10000]
  const row = await db.prepare(`SELECT json_extract(snapshot,'$.git') AS job FROM flight WHERE ${current}`).bind(...args).first()
  if (!row) return reply(409)
  const job = JSON.parse(row.job ?? 'null')
  if (job?.expires > now) {
    if (job.id !== id) return reply(409)
    if (!job.result) return reply(202)
    const taken = await db.prepare(`UPDATE flight SET snapshot=json_remove(snapshot,'$.git') WHERE ${current}
      AND json_extract(snapshot,'$.git.id')=? AND json_extract(snapshot,'$.git.expires')=? RETURNING seq`)
      .bind(...args,id,job.expires).first()
    return taken ? reply(200, job.result) : reply(409)
  }
  const added = await db.prepare(`UPDATE flight SET snapshot=json_set(snapshot,'$.git',json_object('id',?,'expires',?))
    WHERE ${current} AND coalesce(json_extract(snapshot,'$.git.expires'),0)<=? RETURNING seq`)
    .bind(id, now + 12000, ...args, now).first()
  return reply(added ? 202 : 409)
}

async function digestOf(value) {
  const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value))
  return Array.from(new Uint8Array(bytes), b => b.toString(16).padStart(2, '0')).join('')
}

async function publisherRun(run, site) {
  return site?.slot ? site.slot + (await digestOf(site.slot + run)).slice(0, 31) : run
}

// A read-only channel for the current publisher. The viewer stream never carries request IDs.
export function publisherSocket(socket, db, run, project, allowed = () => true) {
  let timer, reads = 0, last
  const stop = () => clearTimeout(timer)
  socket.addEventListener('close', stop)
  socket.addEventListener('error', stop)
  socket.addEventListener('message', () => socket.close(1008, 'Read only'))
  async function next() {
    if (socket.readyState !== 1) return
    try {
      if (!allowed()) return socket.close(1008)
      const row = await db.prepare(`SELECT json_extract(snapshot,'$.git') AS job FROM flight
        WHERE id=1 AND run=? AND json_extract(snapshot,'$.project')=?`).bind(run, project).first()
      if (socket.readyState !== 1) return
      if (!row || !allowed()) return socket.close(1008)
      const job = JSON.parse(row.job ?? 'null')
      if (job?.expires > Date.now() && !job.result && last !== job.id) socket.send(last = job.id)
      if (++reads >= 40) return socket.close(1000,'Renew')
      timer = setTimeout(next, 850)
    } catch { socket.close(1011,'Retry') }
  }
  next()
}

// The private Sites gateway authenticates viewers and consumes service credentials.
// Never accept writes from a browser, even from the signed-in viewer.
export async function flight(request, db, now = Date.now(), viewer = true, site = null) {
  if (request.method === 'GET') {
    const key = request.headers.get('X-PeekPal-Changes')
    if (viewer && key) return changes(db, key, now)
    const params = new URL(request.url).searchParams
    const version = params.get('events')
    const cursor = version === '5' && /^(\d{1,9})[.](\d{1,9})$/.exec(request.headers.get('X-PeekPal-Voice'))
    const result = await readFlight(db, now, viewer, cursor, site)
    if (!result) return reply(200)
    const { row, viewerRun } = result
    let { snapshot } = result
    if (!snapshot) return reply(200, { run: viewerRun, seq: row.seq, snapshot: null })
    delete snapshot.project
    delete snapshot.git
    delete snapshot.onChange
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
      return reply(200, { run: viewerRun, seq: row.seq, snapshot })
    }
    delete snapshot.voice
    if (version !== '4' && snapshot.story) delete snapshot.story.turn
    if (!['3', '4'].includes(version)) delete snapshot.story
    if (!['2', '3', '4'].includes(version)) delete snapshot.flight
    if (!['1', '2', '3', '4'].includes(version)) {
      delete snapshot.codex.events
      delete snapshot.claude.events
    }
    return reply(200, { run: viewerRun, seq: row.seq, snapshot })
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
  const project = request.headers.get('X-PeekPal-Project')
  if (project !== null && !/^[a-f0-9]{32}$/.test(project)) return reply(400)
  const answer = input?.changes
  if (answer !== undefined) {
    if (typeof answer?.id !== 'string' || !/^[0-9a-f]{32}$/.test(answer.id) ||
        Object.keys(answer).length !== 2 || !(validChanges(answer.data) || JSON.stringify(answer.data) === '{}')) return reply(400)
    if (project && !('snapshot' in input) && typeof input.run === 'string' && /^[a-f0-9]{32}$/.test(input.run)) {
      // Never turn a Git answer into activity, a new voice offer or a renewed lease.
      const saved = await db.prepare(`UPDATE flight SET snapshot=json_set(snapshot,'$.git.result',json(?))
        WHERE id=1 AND run=? AND json_extract(snapshot,'$.project')=? AND json_extract(snapshot,'$.git.id')=?
        AND json_extract(snapshot,'$.git.expires')>? AND json_extract(snapshot,'$.git.result') IS NULL RETURNING seq`)
        .bind(JSON.stringify(answer.data), await publisherRun(input.run, site), project, answer.id, now).first()
      return reply(saved ? 200 : 409)
    }
    if (!input.snapshot?.ready || project) return reply(400)
    delete input.changes
  }
  if (!packet(input)) return reply(400)
  if (length > eventLimit && length - input.snapshot.voice.line.chunks.reduce((n, c) => n + c.length, 0) > eventLimit)
    return reply(413)
  // A visible run ID is not proof of ownership. Dual publishers get disjoint
  // run IDs. Windows of the same computer still compete for its single lease.
  input.run = await publisherRun(input.run, site)
  const { run, seq, snapshot } = input
  // Clear the payload but retain its sequence for the lease. An old request
  // cannot resurrect the flight. A different run can claim a cleared slot.
  // Old clients can clear at their last sequence without incrementing it.
  if (snapshot?.ready && request.headers.get('X-PeekPal-Events') === '1') snapshot.onChange = 1
  if (snapshot?.onChange && project) snapshot.project = project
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
        'git',CASE WHEN json_extract(flight.snapshot,'$.git.expires')>excluded.received
          AND json_extract(flight.snapshot,'$.project') IS json_extract(excluded.snapshot,'$.project')
          AND json_extract(excluded.snapshot,'$.ready') THEN json_extract(flight.snapshot,'$.git') END,
        'listenUntil',CASE WHEN json_extract(flight.snapshot,'$.listenUntil')>excluded.received
          THEN json_extract(flight.snapshot,'$.listenUntil') END))
      ELSE excluded.snapshot END
    WHERE (flight.received<=? AND flight.run!=excluded.run AND excluded.snapshot!='null')
       OR (flight.run=excluded.run AND (flight.seq<excluded.seq OR
          (flight.seq=excluded.seq AND excluded.snapshot='null' AND flight.snapshot!='null')))
       OR (flight.run!=excluded.run AND flight.snapshot='null' AND excluded.snapshot!='null')
    RETURNING json_extract(snapshot,'$.listenUntil') AS until_ms, json_extract(snapshot,'$.git') AS job`,
    )
    .bind(run, seq, now, run, now, raw, raw, now - lifetime)
    .first()
  if (!result) return reply(409)
  const response = reply(200, result.until_ms ? result.until_ms - now : null)
  const job = JSON.parse(result.job ?? 'null')
  if (snapshot?.project) response.headers.set('X-PeekPal-Project',project)
  if (!snapshot?.project && job && !job.result) {
    if (answer?.id === job.id) {
      await db.prepare("UPDATE flight SET snapshot=json_set(snapshot,'$.git.result',json(?)) WHERE id=1 AND run=? AND json_extract(snapshot,'$.git.id')=?")
        .bind(JSON.stringify(answer.data), run, job.id).run()
    } else response.headers.set('X-PeekPal-Changes', job.id)
  }
  response.headers.set('X-PeekPal-Kind', '1')
  response.headers.set('X-PeekPal-Original', '1')
  response.headers.set('X-PeekPal-Activity', '1')
  response.headers.set('X-PeekPal-Status', '2')
  return response
}

// Worker requests may run in different isolates. D1 holds the single source of
// truth. Bound each subscription and let the viewer renew at the current cursor.
function stream(request, db, shared) {
  const url = new URL(request.url)
  const origin = request.headers.get('Origin')
  if (origin && origin !== url.origin) return reply(403)
  if (request.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return reply(426)
  const [client, server] = Object.values(new WebSocketPair())
  server.accept()
  const native = request.headers.get('X-PeekPal-Original') === '1'
  subscribe(server, url, db, native, shared, request.headers.get('X-PeekPal-Feeds') === '2')
  return new Response(null, { status: 101, webSocket: client })
}

// Socket reads use the existing filtered snapshot and short voice grant.
export async function notification(read, db, site = false) {
  let headline
  const options = site ? { onHeadline(text) { headline = text } } : null
  const event = await (await flight(read, db, Date.now(), true, options)).json()
  const voice = event?.snapshot?.voice
  const line = voice?.line
  if (voice) delete voice.line
  // Older viewers validate story keys strictly but ignore extra envelope fields.
  const kind = event?.snapshot?.story?.kind
  if (kind) delete event.snapshot.story.kind
  return { event, line, headline, kind }
}

// One atomic frame ties the exact headline to its audio. The first four
// bytes give the UTF-8 header length, followed by up to five raw PCM chunks.
// Keep only offsets per listener. A new socket can overlap the previous one.
export function sendUpdate(socket, state, { event, line, headline, kind }) {
  const audio = line?.id ?? 0
  const feed = state.feed
  const value = JSON.stringify(state.notify ? { event, audio, headline, kind, feed } : event)
  if (value === state.previous && Date.now() - state.sent < 8000) return
  // A dual update may queue the other publisher's full frame in this tick.
  if (socket.bufferedAmount > (feed === undefined ? 128 : 384) * 1024) {
    if (socket.terminate) socket.terminate()
    else socket.close(1011, 'Slow listener')
    return
  }
  if (line && state.binary) {
    const same = state.run === event.run && state.id === audio
    const skip = same ? Math.max(0, Math.min(line.chunks.length, state.next - line.first)) : 0
    const first = line.first + skip
    const header = new TextEncoder().encode(JSON.stringify({ event, audio, kind, first, end: line.end, feed }))
    const chunks = line.chunks.slice(skip).map(chunk => atob(chunk))
    const frame = new Uint8Array(4 + header.length + chunks.reduce((n, chunk) => n + chunk.length, 0))
    new DataView(frame.buffer).setUint32(0, header.length, true)
    frame.set(header, 4)
    let at = 4 + header.length
    for (const chunk of chunks)
      for (let i = 0; i < chunk.length; i++) frame[at++] = chunk.charCodeAt(i)
    socket.send(frame.buffer)
    state.run = event.run
    state.id = audio
    state.next = Math.max(same ? state.next : 0, line.first + line.chunks.length)
  } else socket.send(value)
  state.previous = value
  state.sent = Date.now()
}

export function subscribe(server, url, db, native = false, shared = false, both = false) {
  const wants = native ? '4' : url.searchParams.get('activity')
  const notify = url.searchParams.get('notify') === '1'
  const binary = notify && url.searchParams.get('voice') === '2'
  const sound = binary || (notify && url.searchParams.get('voice') === '1')
  const dual = shared && both && notify
  const states = dual ? [0, 1].map(feed => ({ notify, binary, feed })) : [{ notify, binary }]
  let preferred
  const read = new Request(url.origin + '/api/flight?events=' + (sound ? '5' : '4') +
    (['1', '2', '3', '4'].includes(wants) ? '&activity=' + wants : ''), {
      headers: sound ? { 'X-PeekPal-Voice': '0.0' } : {},
    })
  let timer, reads = 0
  const stop = () => clearTimeout(timer)
  server.addEventListener('close', stop)
  server.addEventListener('error', stop)
  server.addEventListener('message', () => server.close(1008, 'Read only'))
  async function next() {
    try {
      if (server.readyState !== 1) return
      if (shared && !dual) preferred = await selectFeed(db, Date.now(), preferred)
      const updates = await Promise.all(states.map(state =>
        notification(read, publisherDB(db, dual ? String(state.feed) : preferred), true)))
      for (const [i, update] of updates.entries()) {
        if (server.readyState !== 1) return
        if (url.searchParams.get('activity') !== '4') delete update.headline
        sendUpdate(server, states[i], update)
      }
      reads += shared ? 2 : 1
      if (reads >= 40) return server.close(1000, 'Renew')
      timer = setTimeout(next, updates.some(u => u.line) ? 320 : sound ? 500 : updates.some(u => u.event) ? 750 : 2000)
    } catch {
      server.close(1011, 'Reconnect')
    }
  }
  next()
}

export default {
  async fetch(request, env) {
    const path = new URL(request.url).pathname
    const windows = env.PEEKPAL_WINDOWS_PUBLISHER_SHA256
    const shared = /^[a-f0-9]{64}$/.test(windows) && windows !== env.PEEKPAL_PUBLISHER_SHA256
    if (path === '/api/stream') return stream(request, env.DB, shared)
    if (path === '/api/flight' || path === '/api/publisher') {
      // Sites authenticates the reader before dispatch. Only a registered desktop has
      // the additional publishing key. A missing verifier must fail closed.
      if (path === '/api/flight' && request.method !== 'POST') {
        const now = Date.now()
        const key = request.headers.get('X-PeekPal-Changes')
        const slot = shared && await selectFeed(env.DB, now, null, key)
        if (shared && key && !slot) return reply(409)
        return flight(request, publisherDB(env.DB, slot), now, true, {})
      }
      const key = request.headers.get('X-PeekPal-Publisher')
      if (!key || !/^[a-f0-9]{64}$/.test(key)) return reply(403)
      const primary = env.PEEKPAL_PUBLISHER_SHA256
      if (!/^[a-f0-9]{64}$/.test(primary)) return reply(403)
      const digest = await digestOf(key)
      if (digest !== primary && digest !== windows) return reply(403)
      const slot = shared ? (digest === primary ? '0' : '1') : null
      const db = publisherDB(env.DB, slot)
      if (path === '/api/publisher') {
        if (request.headers.has('Origin') || request.headers.has('Sec-Fetch-Site') ||
            request.headers.has('oai-authenticated-user-id')) return reply(403)
        const run = request.headers.get('X-PeekPal-Run')
        const project = request.headers.get('X-PeekPal-Project')
        if (![run,project].every(value => /^[a-f0-9]{32}$/.test(value))) return reply(400)
        if (request.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return reply(426)
        const [client, server] = Object.values(new WebSocketPair())
        server.accept()
        publisherSocket(server, db, await publisherRun(run, { slot }), project)
        return new Response(null, { status: 101, webSocket: client })
      }
      const response = await flight(request, db, Date.now(), true, { slot })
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
