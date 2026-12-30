// A disposable Mac viewer for the locked-phone CarPlay trial.
// --headless replays both headlines locally without pairing or claiming dashboard coverage.
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { join } from 'node:path'
import { createInterface } from 'node:readline/promises'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './app.js'
import { storyHome, fixtureArgs } from './story-home.js'

const headless = process.argv[2] === '--headless'
if (process.platform !== 'darwin' || (!headless && !process.stdin.isTTY))
  throw new Error('Use a Mac terminal or run node tests/carplay.mjs --headless on macOS.')

const cleanup = []
const { home, env, project, chat, user, agent } = storyHome({ after: fn => cleanup.push(fn) })
const app = join(home, 'app')
const controller = new AbortController()
const { signal } = controller
const stop = () => controller.abort(new Error('CarPlay trial stopped before completion'))
for (const name of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.once(name, stop)
const limit = setTimeout(stop, 10 * 60_000)
let viewer, closed, terminal, output = ''

async function until(line) {
  const deadline = Date.now() + 20000
  while (!output.split('\n').includes(line)) {
    if (Date.now() > deadline) throw new Error('Missing ' + line + '\n' + output.slice(-800))
    await wait(100, undefined, { signal })
  }
}

try {
  install(app)
  execFileSync('git', ['init', '-q'], { cwd: project, env })
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, timeout: 60000 })
  signal.throwIfAborted()
  const session = chat(user('Check sample project'))
  viewer = spawn(godot, [...(headless ? ['--headless'] : []), '--path', app,
    '--script', join(import.meta.dirname, 'carplay.gd'), '--', ...fixtureArgs(env),
    '--project=' + project, '--view=plane'], { env })
  closed = once(viewer, 'close')
  closed.then(stop, error => controller.abort(error))
  viewer.stdout.on('data', chunk => { output += chunk })
  viewer.stderr.pipe(process.stderr, { end: false })
  await until('watching 1')
  if (!headless) {
    console.log('Pair only an unpaired trial installation with this viewer. Confirm matching codes and LIVE.')
    terminal = createInterface({ input: process.stdin, output: process.stdout })
    terminal.on('SIGINT', stop)
    terminal.on('close', stop)
  }
  for (const text of ['Working', 'Passed']) {
    if (terminal) await terminal.question('Press Return to send ' + text + '. ', { signal })
    session.append(agent(text))
    await until('Mac snapshot ' + text)
    console.log('Mac snapshot', text)
  }
  if (terminal) await terminal.question('Check CarPlay, stop playback and forget only the trial Mac. Return to close. ', { signal })
} finally {
  clearTimeout(limit)
  terminal?.close()
  if (viewer?.exitCode === null && !viewer.signalCode) viewer.kill()
  const force = setTimeout(() => viewer?.kill('SIGKILL'), 3000)
  try { await closed } finally {
    clearTimeout(force)
    for (const remove of cleanup) remove()
  }
}
