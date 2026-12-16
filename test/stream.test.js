// Two real loopback clients consume one reader. Rejected requests must
// see no state, even if they know the project URL.
import test from 'node:test'
import assert from 'node:assert/strict'
import { once } from 'node:events'
import { get } from 'node:http'
import { createFeed, host } from '../src/stream.js'

test('authorize, share, suppress duplicates, reconnect and stop on loss', { timeout: 8000 }, async t => {
  let polls = 0
  let state = { sessions: [{ id: 1 }, { id: 2 }], loading: 0, unavailable: 0 }
  const feed = createFeed({ poll() {
    polls++
    if (!state) throw new Error('lost')
    return state
  } }, 'test')
  t.after(() => feed.close())
  feed.server.listen(0, host)
  await once(feed.server, 'listening')
  const port = feed.server.address().port
  async function connect(headers = {}) {
    const req = get({ host, port, path: '/events', headers: { authorization: 'Bearer test', ...headers } })
    const [res] = await once(req, 'response')
    return res
  }
  for (const headers of [{ authorization: '' }, { authorization: 'Bearer wrong' },
    { host: 'other' }, { origin: 'https://example.com' }]) {
    const res = await connect(headers)
    assert.equal(res.statusCode, 403)
    let body = ''
    for await (const chunk of res) body += chunk
    assert.equal(body, '')
  }
  const viewers = await Promise.all([connect(), connect()])
  const frames = viewers.map(() => [])
  for (const [i, res] of viewers.entries()) {
    res.setEncoding('utf8')
    res.on('data', data => frames[i].push(data))
    if (!frames[i].length) await once(res, 'data')
    assert.match(frames[i][0], /id: 1\nevent: snapshot/)
  }
  assert.equal(polls, 1)
  feed.poll()
  state = { ...state, sessions: [{ id: 2 }, { id: 3 }] }
  const next = viewers.map(res => once(res, 'data'))
  feed.poll()
  await Promise.all(next)
  assert.equal(polls, 3)
  assert.equal(frames[0].length, 2)
  assert.deepEqual(frames[0], frames[1])
  assert.match(frames[0][1], /id: 2\nevent: update\ndata: {"sessions":\[{"id":3}\],"removed":\[1\]/)
  const newcomer = await connect()
  const [snapshot] = await once(newcomer, 'data')
  assert.equal(snapshot.toString(), 'id: 2\nevent: snapshot\ndata: ' + JSON.stringify(state) + '\n\n')
  assert.equal(polls, 3)
  const closed = [...viewers, newcomer].map(res => new Promise(resolve => res.on('close', resolve)))
  state = null
  assert.throws(() => feed.poll(), /lost/)
  await Promise.all(closed)
})
