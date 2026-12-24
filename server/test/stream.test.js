import test from 'node:test'
import assert from 'node:assert/strict'
import { once } from 'node:events'
import { get } from 'node:http'
import { setTimeout as wait } from 'node:timers/promises'
import { createStoryFeed, encode, host, storiesPath } from '../src/stream.js'
import { createStoryUpdates } from '../src/story-updates.js'

test('story SSE authenticates, shares published stories and restores the latest on reconnect', async t => {
  const feed = createStoryFeed('test')
  t.after(() => feed.close())
  feed.server.listen(0, host)
  await once(feed.server, 'listening')
  const port = feed.server.address().port
  async function connect(headers = {}) {
    const request = get({ host, port, path: storiesPath, headers: { authorization: 'Bearer test', ...headers } })
    const [response] = await once(request, 'response')
    return response
  }
  for (const headers of [{ authorization: '' }, { authorization: 'Bearer wrong' },
    { host: 'other' }, { origin: 'https://example.com' }]) {
    const response = await connect(headers)
    assert.equal(response.statusCode, 403)
    let body = ''
    for await (const chunk of response) body += chunk
    assert.equal(body, '')
  }
  const viewers = await Promise.all([connect(), connect()])
  for (const response of viewers) response.setEncoding('utf8')
  assert.deepEqual(await Promise.all(viewers.map(res => once(res, 'data'))),
    [[encode(1, 'snapshot', {})], [encode(1, 'snapshot', {})]])
  const next = viewers.map(response => once(response, 'data'))
  const story = { sourceRevision: 2, markdown: '# PeekPal · Project update' }
  feed.publish(story)
  assert.deepEqual(await Promise.all(next),
    [[encode(2, 'story.updated', story)], [encode(2, 'story.updated', story)]])
  const newcomer = await connect()
  newcomer.setEncoding('utf8')
  assert.deepEqual(await once(newcomer, 'data'), [encode(2, 'snapshot', { story })])
})

test('a burst of activity reaches a healthy viewer, and a newcomer sees the active turns', async t => {
  const turns = []
  const feed = createStoryFeed('test', () => turns)
  t.after(() => feed.close())
  feed.server.listen(0, host)
  await once(feed.server, 'listening')
  async function connect() {
    const request = get({ host, port: feed.server.address().port, path: storiesPath, headers: { authorization: 'Bearer test' } })
    const [response] = await once(request, 'response')
    return response.setEncoding('utf8')
  }
  const viewer = await connect()
  let received = ''
  viewer.on('data', data => { received += data })
  const events = Array.from({ length: 400 }, (_, tool) => ({ event: 'tool.started', data: { tool, kind: 'command' } }))
  feed.publishActivity(events)
  feed.publishActivity(events)
  feed.publish({ sourceRevision: 1, markdown: '# After the burst' })
  const deadline = Date.now() + 2000
  while (!received.includes('After the burst') && Date.now() < deadline) await wait(5)
  assert.equal(received.match(/event: tool.started/g)?.length, 800)
  assert.match(received, /id: 802\nevent: story.updated/)

  turns.push({ session: 1, turn: 1 })
  assert.deepEqual(await once(await connect(), 'data'), [encode(802, 'snapshot', {
    story: { sourceRevision: 1, markdown: '# After the burst' }, active: turns,
  })])
})

test('only a viewer that stopped reading is disconnected', async t => {
  const feed = createStoryFeed('test')
  t.after(() => feed.close())
  feed.server.listen(0, host)
  await once(feed.server, 'listening')
  const sockets = []
  feed.server.on('connection', socket => sockets.push(socket))
  async function connect() {
    const request = get({ host, port: feed.server.address().port, path: storiesPath, headers: { authorization: 'Bearer test' } })
    const [response] = await once(request, 'response')
    return response.on('error', () => {})
  }
  const stuck = await connect()
  stuck.pause()
  const healthy = await connect()
  healthy.resume()
  const data = { filler: 'x'.repeat(256 * 1024) }
  for (let i = 0; i < 80 && !sockets[0].destroyed; i++) {
    feed.publishActivity([{ event: 'tool.started', data }])
    await wait(2)
  }
  assert.equal(sockets[0].destroyed, true)
  assert.equal(sockets[1].destroyed, false)
})

test('candidates start immediately, join the pending run, and can produce no story', async t => {
  const jobs = []
  const published = []
  const updates = createStoryUpdates({
    intervalMs: 30,
    summarize: (candidate, previous, signal) => new Promise(resolve => jobs.push({ candidate, previous, signal, resolve })),
    publish: story => published.push(story),
  })
  t.after(() => updates.stop())
  async function until(predicate) {
    const deadline = Date.now() + 2000
    while (!predicate() && Date.now() < deadline) await wait(5)
    assert.ok(predicate())
  }

  await wait(40)
  assert.equal(jobs.length, 0)
  const observe = (sourceRevision, path, offset) => updates.observe({
    sourceRevision, files: ['one', 'two'], changed: [{ path, offset }],
  })
  observe(1, 'one', 10)
  assert.equal(jobs.length, 1)
  observe(2, 'one', 20)
  observe(3, 'two', 30)
  assert.equal(jobs.length, 1)
  jobs[0].resolve(null)
  await until(() => jobs.length === 2)
  assert.equal(jobs[1].candidate.sourceRevision, 3)
  assert.deepEqual(jobs[1].candidate.changed, [{ path: 'one', offset: 20 }, { path: 'two', offset: 30 }])
  assert.equal(jobs[1].previous, null)
  assert.deepEqual(published, [])
  jobs[1].resolve('# A meaningful result')
  await until(() => published.length === 1)
  assert.deepEqual(published[0], { sourceRevision: 3, markdown: '# A meaningful result' })
  observe(3, 'two', 30)
  await wait(60)
  assert.equal(jobs.length, 2)
  observe(4, 'two', 40)
  assert.equal(jobs[2].previous, '# A meaningful result')
  updates.stop()
  assert.equal(jobs[2].signal.aborted, true)
  jobs[2].resolve('# Late response')
})
