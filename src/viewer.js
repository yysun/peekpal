// Consume only PeekPal's single-line JSON events. Raw mode preserves the
// actual frame, including its blank line. Never buffer an unbounded terminal.
import { get } from 'node:http'
import { once } from 'node:events'
import { host, port } from './stream.js'

function format(data, event) {
  const lines = []
  if (event === 'snapshot') lines.push('PeekPal · ' + data.sessions.length + ' recent sessions')
  for (const id of data.removed ?? []) lines.push('#' + id + ' · removed')
  for (const s of data.sessions) {
    const time = new Date(s.updatedAt).toLocaleTimeString()
    lines.push(time + '  #' + s.id + ' · ' + s.state + (s.partial ? ' · partial history' : ''))
    if (s.progress) lines.push('  Progress  ' + s.progress)
    if (s.answer) lines.push('  Answer    ' + s.answer)
    for (const field of s.withheld) lines.push('  Filtered ' + field)
    if (s.state === 'ended' && !s.answer && !s.withheld.includes('answer')) lines.push('  Answer unavailable')
    const facts = []
    for (const key of ['commands', 'edits']) {
      const counts = s[key]
      if (counts.passed || counts.failed) facts.push(key + ' ' + counts.passed + ' passed, ' + counts.failed + ' failed')
    }
    if (s.files?.distinct) {
      const { added, updated, deleted, distinct } = s.files
      facts.push('files ' + added + ' added, ' + updated + ' updated, ' + deleted + ' deleted, ' + distinct + ' distinct')
    }
    if (s.tokens !== null) facts.push(s.tokens + ' session tokens')
    if (facts.length) lines.push('  ' + facts.join(' · '))
  }
  if (data.loading || data.unavailable || !lines.length) {
    lines.push(data.loading + ' loading · ' + data.unavailable + ' unavailable')
  }
  return lines.join('\n') + '\n'
}

export async function watch(token, mode) {
  const request = get({ host, port, path: '/events', headers: { Authorization: 'Bearer ' + token } })
  const [response] = await once(request, 'response')
  if (response.statusCode !== 200 || response.headers['content-type'] !== 'text/event-stream') {
    response.destroy()
    throw new Error('Connection rejected')
  }
  response.setEncoding('utf8')
  let buffer = ''
  for await (const chunk of response) {
    buffer += chunk
    let boundary
    while ((boundary = buffer.indexOf('\n\n')) !== -1) {
      const frame = buffer.slice(0, boundary + 2)
      buffer = buffer.slice(boundary + 2)
      let output = frame
      if (mode !== '--sse') {
        const [idLine, eventLine, body] = frame.split('\n')
        const id = Number(idLine.slice(4))
        const event = eventLine.slice(7)
        const data = JSON.parse(body.slice(6))
        output = mode === '--json' ? JSON.stringify({ id, event, data }) + '\n' : format(data, event)
      }
      if (!process.stdout.write(output)) await once(process.stdout, 'drain')
    }
  }
  throw new Error('Stream closed')
}
