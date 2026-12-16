#!/usr/bin/env node
// The foreground server owns the temporary credential. Viewers in the same
// directory attach without passing secrets through command arguments.
import { createHash, randomBytes } from 'node:crypto'
import { once } from 'node:events'
import { constants, closeSync, fstatSync, openSync, readFileSync, realpathSync,
  renameSync, unlinkSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join } from 'node:path'
import { createFeed, host, port } from '../src/stream.js'
import { watch } from '../src/viewer.js'

const project = realpathSync(process.cwd())
const hash = createHash('sha256').update(project).digest('hex')
const suffix = port === 4321 ? '' : '-' + port
const file = join(tmpdir(), 'peekpal-' + process.getuid() + '-' + hash + suffix + '.key')

function readKey() {
  const fd = openSync(file, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    const s = fstatSync(fd)
    if (!s.isFile() || s.uid !== process.getuid() || s.nlink !== 1 || (s.mode & 0o077) || s.size !== 64) {
      throw new Error('Invalid credential')
    }
    const key = readFileSync(fd, 'utf8')
    if (!/^[a-f0-9]{64}$/.test(key)) throw new Error('Invalid credential')
    return key
  } finally {
    closeSync(fd)
  }
}

async function serve() {
  const { Archive } = await import('../src/archive.js')
  const key = randomBytes(32).toString('hex')
  const feed = createFeed(new Archive(join(homedir(), '.codex'), project), key)
  feed.server.listen(port, host)
  await once(feed.server, 'listening')
  const pending = file + '.' + randomBytes(8).toString('hex')
  try {
    writeFileSync(pending, key, { mode: 0o600, flag: 'wx' })
    renameSync(pending, file)
  } catch (error) {
    feed.close()
    try { unlinkSync(pending) } catch {}
    throw error
  }
  let timer
  function stop() {
    clearTimeout(timer)
    try {
      if (readKey() === key) unlinkSync(file)
    } catch {
      console.error('Check the temporary credential. Cleanup failed.')
      process.exitCode = 1
    }
    feed.close()
    for (const signal of signals) process.off(signal, stop)
  }
  const signals = ['SIGINT', 'SIGTERM', 'SIGHUP']
  for (const signal of signals) process.on(signal, stop)
  function tick() {
    try {
      feed.poll()
      timer = setTimeout(tick, 2000)
    } catch {
      console.error('Codex archive access or identity changed. Reading stopped. Check the archive and restart.')
      process.exitCode = 1
      stop()
    }
  }
  timer = setTimeout(tick, 2000)
  console.error('PeekPal listening on http://' + host + ':' + port + '/events · run peekpal watch in the same directory')
}

const [action, mode, ...rest] = process.argv.slice(2)
process.stdout.on('error', error => process.exit(error.code === 'EPIPE' ? 0 : 1))
if (action === 'serve' && !mode && !rest.length) {
  try {
    await serve()
  } catch (error) {
    console.error(error.code === 'EADDRINUSE' ? 'Port ' + port + ' is in use. Choose another PEEKPAL_PORT.' :
      'Cannot start PeekPal. Check the local Codex Desktop archive, permissions and loopback access.')
    process.exitCode = 1
  }
} else if (action === 'watch' && [undefined, '--json', '--sse'].includes(mode) && !rest.length) {
  try {
    await watch(readKey(), mode)
  } catch {
    console.error('Feed unavailable. Check serve in this directory, then reconnect with watch.')
    process.exitCode = 1
  }
} else {
  console.error('Usage: peekpal serve | peekpal watch [--sse | --json]')
  if (action && action !== '--help') process.exitCode = 1
}
