import { readdirSync, watch } from 'node:fs'
import { join } from 'node:path'

const databaseSignal = /^(?:state|thread_history|turn_metadata)_\d+\.sqlite(?:-wal)?$/

export function startSessionWakeups({ codexHome: root, claudeHome }, refresh, onError,
  { debounceMs = 400, fallbackMs = 15_000 } = {}) {
  let rootWatch
  let sessionsWatch
  let claudeWatch
  let interval
  let timer
  let running = false
  let pending = false
  let stopped = false
  const walWatches = new Map()

  function request() {
    if (stopped) return
    pending = true
    if (!running && !timer) timer = setTimeout(run, debounceMs)
  }

  async function run() {
    timer = undefined
    pending = false
    running = true
    try {
      await refresh()
    } catch (error) {
      if (!stopped) {
        stop()
        onError(error)
      }
    } finally {
      running = false
      if (pending) request()
    }
  }

  function installWal(name) {
    if (stopped || walWatches.has(name) || !databaseSignal.test(name) || !name.endsWith('-wal')) return
    try {
      const watcher = watch(join(root, name), { persistent: false }, event => {
        if (event === 'rename') close()
        request()
      })
      function close() {
        watcher.close()
        if (walWatches.get(name) === watcher) walWatches.delete(name)
      }
      walWatches.set(name, watcher)
      watcher.on('error', close)
    } catch {
      // A checkpoint can replace a WAL between discovery and registration.
    }
  }

  function install() {
    if (stopped) return
    if (!rootWatch) {
      try {
        rootWatch = watch(root, { persistent: false }, (event, name) => {
          if (name === 'sessions' && event === 'rename') {
            sessionsWatch?.close()
            sessionsWatch = undefined
            install()
          }
          if (name && databaseSignal.test(name)) installWal(name)
          if (!name || name === 'sessions' || name === 'auth.json' || databaseSignal.test(name)) request()
        })
        rootWatch.on('error', () => {
          rootWatch?.close()
          rootWatch = undefined
        })
      } catch {
        // The fallback will retry installing the watcher.
      }
    }
    if (!sessionsWatch) {
      try {
        sessionsWatch = watch(join(root, 'sessions'), { recursive: true, persistent: false }, (event, name) => {
          if (event === 'rename' || !name || name.endsWith('.jsonl')) request()
        })
        const watcher = sessionsWatch
        watcher.on('error', () => {
          watcher.close()
          if (sessionsWatch === watcher) sessionsWatch = undefined
        })
      } catch {
        // A new Codex home may not have created its sessions directory yet.
      }
    }
    if (!claudeWatch) {
      try {
        const watcher = watch(join(claudeHome, 'projects'), { recursive: true, persistent: false }, (event, name) => {
          if (!name || name.endsWith('.jsonl')) request()
        })
        claudeWatch = watcher
        watcher.on('error', () => {
          watcher.close()
          if (claudeWatch === watcher) claudeWatch = undefined
        })
      } catch {
        // Claude Code may not be installed. The fallback will look again.
      }
    }
    try {
      for (const name of readdirSync(root)) installWal(name)
    } catch {
      // Directory discovery also retries on the fallback interval.
    }
  }

  function stop() {
    stopped = true
    rootWatch?.close()
    sessionsWatch?.close()
    claudeWatch?.close()
    for (const watcher of walWatches.values()) watcher.close()
    walWatches.clear()
    clearInterval(interval)
    clearTimeout(timer)
  }

  install()
  interval = setInterval(() => {
    install()
    request()
  }, fallbackMs)
  return stop
}
