// Exercise the actual system window, including updates while the launcher thread is blocked.
import test from 'node:test'
import assert from 'node:assert/strict'
import { once } from 'node:events'
import { splash } from '../app/scripts/splash.mjs'

test('native splash paints setup and model phases and closes on either handoff', {
  skip: !['darwin', 'win32'].includes(process.platform), timeout: 20000
}, async t => {
  for (const end of ['ready', 'minimized']) {
    const ui = splash()
    t.after(ui.close)
    const exit = once(ui.child, 'close')
    let output = ''
    ui.child.stderr.on('data', data => { output += data })
    ui.update('downloading')
    await once(ui.child.stderr, 'data')
    assert.match(output, /Downloading Godot/)
    ui.graphics()
    const block = () => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 400)
    block()
    ui.observe('startup both\r\n')
    block()
    ui.observe('startup ' + end + '\r\n')
    await exit
    assert.match(output, /Loading graphics[\s\S]*Starting Ollama and Qwen/)
  }
})
