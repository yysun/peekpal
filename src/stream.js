// One local feed fans out one polling result. Every connection starts with
// a replacement snapshot, so no archive of past frames is necessary.
import { createServer } from 'node:http'
import { isDeepStrictEqual } from 'node:util'

export const host = '127.0.0.1'
const selected = process.env.PEEKPAL_PORT ?? '4321'
if (!/^[1-9][0-9]{0,4}$/.test(selected) || Number(selected) > 65535) {
  throw new RangeError('PEEKPAL_PORT must be a decimal port from 1 to 65535')
}
export const port = Number(selected)

export function encode(id, event, data) {
  return 'id: ' + id + '\nevent: ' + event + '\ndata: ' + JSON.stringify(data) + '\n\n'
}

export function createFeed(reader, token) {
  let state = reader.poll()
  let revision = 1
  const clients = new Set()
  const server = createServer((req, res) => {
    if (req.method !== 'GET' || req.url !== '/events' ||
        req.headers.host !== host + ':' + server.address()?.port ||
        req.headers.origin !== undefined || req.headers.authorization !== 'Bearer ' + token) {
      res.writeHead(403).end()
      return
    }
    res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store' })
    clients.add(res)
    res.on('close', () => clients.delete(res))
    res.write(encode(revision, 'snapshot', state))
  })

  function close() {
    server.close()
    server.closeAllConnections()
    clients.clear()
  }

  function poll() {
    let next
    try {
      next = reader.poll()
    } catch (error) {
      close()
      throw error
    }
    const before = new Map(state.sessions.map(s => [s.id, s]))
    const changed = []
    for (const session of next.sessions) {
      if (!isDeepStrictEqual(before.get(session.id), session)) changed.push(session)
      before.delete(session.id)
    }
    if (!changed.length && !before.size && next.loading === state.loading &&
        next.unavailable === state.unavailable) return
    state = next
    const frame = encode(++revision, 'update', {
      sessions: changed, removed: [...before.keys()], loading: state.loading, unavailable: state.unavailable,
    })
    for (const client of clients) {
      if (client.writableNeedDrain) client.destroy()
      else client.write(frame)
    }
  }
  return { server, poll, close }
}
