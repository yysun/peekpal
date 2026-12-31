// Native helpers read only fixed labels. Synchronous writes reach them even during a blocking import.
import { spawn } from 'node:child_process'
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'

const labels = {
  preparing: 'Preparing PeekPal…', checking: 'Checking Godot…', waiting: 'Waiting for Godot…',
  downloading: 'Downloading Godot…', verifying: 'Verifying Godot…', importing: 'Preparing graphics…',
  graphics: 'Loading graphics…', workspace: 'Connecting to your workspace…',
  ollama: 'Starting Ollama…', qwen: 'Starting Qwen…', both: 'Starting Ollama and Qwen…'
}

export function splash() {
  const here = import.meta.dirname
  let dir, child, timer, poll, last
  function close() {
    clearTimeout(timer)
    clearInterval(poll)
    process.off('exit', close)
    if (!dir) return
    try { rmSync(dir, { recursive: true, force: true, maxRetries: 2, retryDelay: 20 }) } catch {}
    dir = null
    child?.kill()
  }
  function update(phase) {
    if (!dir || phase === last || !Object.hasOwn(labels, phase)) return
    try {
      writeFileSync(join(dir, 'status'), labels[phase])
      last = phase
    } catch { close() }
  }
  function graphics(log, pid) {
    if (!dir) return
    if (log) poll = setInterval(() => {
      try {
        const text = readFileSync(log, 'utf8')
        if (!pid || Number(/^viewer (\d+)\r?$/m.exec(text)?.[1]) === pid) observe(text)
      } catch {} // The viewer creates its log.
    }, 100).unref()
    update('graphics')
    timer = setTimeout(close, 30000).unref()
  }
  function observe(text) {
    if (/^startup (ready|minimized)\r?$/m.test(text)) return close()
    const phase = [...text.matchAll(/^startup (graphics|workspace|ollama|qwen|both)\r?$/gm)].at(-1)
    if (phase) update(phase[1])
  }
  try {
    dir = mkdtempSync(join(tmpdir(), 'peekpal-splash-'))
    update('preparing')
    const win = process.platform === 'win32'
    const program = win ? join(process.env.SystemRoot, 'System32/WindowsPowerShell/v1.0/powershell.exe') : '/usr/bin/osascript'
    const args = win ? ['-NoProfile', '-NonInteractive', '-STA', '-Command', readFileSync(join(here, 'splash.ps1'), 'utf8')]
      : ['-l', 'JavaScript', join(here, 'splash.js')]
    child = spawn(program, args, { windowsHide: true, cwd: here, stdio: ['ignore', 'ignore', 'pipe'],
      env: { ...process.env, PEEKPAL_OWNER: String(process.pid), PEEKPAL_PROGRESS: join(dir, 'status'),
        PEEKPAL_ICON: join(dirname(here), 'icon.png') } })
    child.once('error', close).once('exit', close)
    process.once('exit', close)
  } catch { close() } // UI is optional, even when the system helper is unavailable.
  return { close, update, graphics, observe, child }
}
