// Stories and live activity stay local to the operator and selected project.
import { createServer } from 'node:http'

export const host = '127.0.0.1'
const selected = process.env.PEEKPAL_PORT ?? '4321'
if (!/^[1-9][0-9]{0,4}$/.test(selected) || Number(selected) > 65535) {
  throw new RangeError('PEEKPAL_PORT must be a decimal port from 1 to 65535')
}
export const port = Number(selected)
export const storiesPath = '/stories'
// A burst of activity can fill the socket buffer for a moment. Only a viewer that stopped reading gets this far behind.
const unreadLimit = 1024 * 1024

export function encode(id, event, data) {
  return 'id: ' + id + '\nevent: ' + event + '\ndata: ' + JSON.stringify(data) + '\n\n'
}

export function createStoryFeed(token, active = () => []) {
  let revision = 1
  let story
  const clients = new Set()
  const server = createServer((req, res) => {
    if (req.method !== 'GET' || req.url !== storiesPath ||
        req.headers.host !== host + ':' + server.address()?.port ||
        req.headers.origin !== undefined || req.headers.authorization !== 'Bearer ' + token) {
      res.writeHead(403).end()
      return
    }
    res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store' })
    clients.add(res)
    res.on('close', () => clients.delete(res))
    const turns = active()
    res.write(encode(revision, 'snapshot', { ...(story && { story }), ...(turns.length && { active: turns }) }))
  })

  function send(frames) {
    for (const client of clients) {
      if (client.writableLength > unreadLimit) client.destroy()
      else client.write(frames)
    }
  }

  function publish(data) {
    story = data
    send(encode(++revision, 'story.updated', data))
  }

  function publishActivity(events) {
    if (events.length) send(events.map(({ event, data }) => encode(++revision, event, data)).join(''))
  }

  function close() {
    server.close()
    server.closeAllConnections()
  }

  return { server, publish, publishActivity, close }
}
