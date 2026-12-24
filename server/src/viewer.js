import { get } from 'node:http'
import { once } from 'node:events'
import { encode, host, port, storiesPath } from './stream.js'

export async function watch(token, mode) {
  const request = get({ host, port, path: storiesPath, headers: { Authorization: 'Bearer ' + token } })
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
        if (mode !== '--json') {
          if (event !== 'snapshot' && event !== 'story.updated') continue
          delete data.active
        }
        output = mode === '--json' ? JSON.stringify({ id, event, data }) + '\n'
          : mode === '--stories' ? encode(id, event, data)
          : ((event === 'snapshot' ? data.story?.markdown : data.markdown) ??
            'PeekPal · waiting for a project story') + '\n\n'
      }
      if (!process.stdout.write(output)) await once(process.stdout, 'drain')
    }
  }
  throw new Error('Stream closed')
}
