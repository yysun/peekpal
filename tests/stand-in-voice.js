// Stands in for scripts/voice_server.py. Notes what it gets in HOME. The text says how it answers.
import { mkdirSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'

export function standIn(home) {
  for (const name of ['kokoro', 'qwen']) {
    const python = join(home, `.local/share/peekpal/${name}/venv/bin/python`)
    mkdirSync(dirname(python), {recursive:true})
    writeFileSync(python, `#!/usr/bin/env node
const { appendFileSync, existsSync, mkdirSync, rmSync } = require('node:fs'), { dirname } = require('node:path')
const [, , , script, engine, path] = process.argv
if (!script.endsWith('voice_server.py')) process.exit(1)
const note = text => appendFileSync(process.env.HOME + '/' + engine, text + '\\n')
const leave = code => { rmSync(path, {force:true}); process.exit(code) }
let windows = 0, timer = setTimeout(leave, 15000, 0) // As the real one, when no window ever comes.
mkdirSync(dirname(path), {recursive:true, mode:0o700}); rmSync(path, {force:true}); note('start')
require('node:net').createServer(link => {
  windows++; clearTimeout(timer)
  const send = (id, sound = Buffer.alloc(0), count = sound.length) => { const head = Buffer.alloc(8); head.writeUInt32LE(id, 0); head.writeUInt32LE(count, 4); link.write(Buffer.concat([head, sound])) }
  const rate = Buffer.alloc(4); rate.writeUInt32LE(24000); send(0, rate)
  link.on('error', () => {}).on('close', () => { if (!--windows) timer = setTimeout(leave, 2000, 0) })
  require('node:readline').createInterface({ input: link }).on('line', row => {
    const { id, language, voice, text } = JSON.parse(row)
    if (!text) return
    note(language + ' ' + (['af_heart', 'zf_001', 'ryan', 'vivian'].includes(voice) ? '' : voice + ' ') + text)
    if (text === 'Die.') leave(1)
    if (text === 'Half.' && !existsSync(process.env.HOME + '/half')) { appendFileSync(process.env.HOME + '/half', ''); send(id, Buffer.alloc(24000)); return setTimeout(leave, 100, 1) }
    if (text === 'Broken.') return send(id, undefined, 0xffffffff)
    if (/Codex|重播/.test(text)) return
    for (let i = 0; i < (/Long/.test(text) ? 60 : 4); i++) send(id, Buffer.alloc(24000, id % 16)) // Half a second each, too faint to hear.
    if (text !== 'Endless.') send(id)
    if (text === 'Last.') setTimeout(leave, 300, 1)
  })
}).listen(path)
`, {mode:0o700})
  }
}
