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
