// A local stand-in for Ollama. It reports the newest finished reply, or nothing worth telling.
import { once } from 'node:events'
import { createServer } from 'node:http'
import { text } from 'node:stream/consumers'

export async function fakeOllama(t, respond, workstreams) {
  const calls = []
  const server = createServer(async (req, res) => {
    const body = JSON.parse(await text(req))
    calls.push(body)
    const prompt = body.messages[1].content
    const { sessions } = JSON.parse(prompt.slice(prompt.indexOf('{')).split('\n\n## ')[0])
    const answer = sessions.flatMap(session => session.messages).findLast(entry => entry.appended && entry.kind === 'answer')
    const reply = respond ? respond(body, calls.length) : { status: 200, story: answer
      ? { meaningful: true, headline: answer.text, context: 'A fixture project.',
          workstreams: workstreams ?? [{ name: 'Fixture', changed: answer.text, open: 'Complete.' }] }
      : { meaningful: false, headline: '', workstreams: [] } }
    res.writeHead(reply.status ?? 200, { 'Content-Type': 'application/json' })
    res.end(JSON.stringify({ message: { content: reply.raw ?? JSON.stringify(reply.story) }, prompt_eval_count: 1, eval_count: 1 }))
  })
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  t.after(() => { server.close(); server.closeAllConnections() })
  return { calls, port: server.address().port }
}
