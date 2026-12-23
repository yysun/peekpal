// Answer history requests from the private store. Reading every chat is slow, so the export runs
// as a separate process and never holds up stories or live activity.
import { spawn } from 'node:child_process'
import { fileURLToPath } from 'node:url'

const cli = fileURLToPath(new URL('../bin/peekpal.js', import.meta.url))

export function createUsageHistory(project, { command = [process.execPath, cli, 'export'], onError = () => {} } = {}) {
  let running = null
  let next = null
  let child = null
  let stopped = false

  function run() {
    return new Promise(resolve => {
      if (stopped) return resolve(false)
      child = spawn(command[0], command.slice(1), { stdio: 'ignore' })
      child.on('error', () => resolve(false))
      child.on('exit', code => resolve(code === 0))
    }).then(ok => {
      child = null
      if (!ok && !stopped) onError(new Error('The usage export failed. Run peekpal export to see why.'))
      return ok
    })
  }

  // An export already under way may have passed a chat that changed since. Wait for one that starts
  // now, and let everyone who is waiting share it.
  function refresh() {
    if (!running) {
      running = run().finally(() => { running = null })
      return running
    }
    next ??= running.then(() => {
      next = null
      return refresh()
    })
    return next
  }

  async function read(since) {
    try {
      return await answer(since)
    } catch (error) {
      if (!stopped) onError(error)
      throw error
    }
  }

  async function answer(since) {
    const fresh = await refresh()
    const { openStore, readUsageHistory } = await import('./usage-store.js')
    const db = openStore()
    try {
      return { since: new Date(since).toISOString(), stale: !fresh, ...readUsageHistory(db, project, since) }
    } finally {
      db.close()
    }
  }

  function stop() {
    stopped = true
    child?.kill()
  }

  return { refresh, read, stop }
}
