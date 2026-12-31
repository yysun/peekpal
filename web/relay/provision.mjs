// Prepare the same Godot runtime and Windows account helper as the live viewer.
// Only public setup arguments go on the command line. Never log private stdin.
import { spawnSync } from 'node:child_process'
import { existsSync, mkdtempSync, realpathSync, rmSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join, resolve } from 'node:path'
import { prepare } from 'godotpal'
import { equip, slashes } from '../../app/scripts/runtime.mjs'

const [workspace, origin, action, ...options] = process.argv.slice(2)
if (!workspace || !origin || !['prepare', 'connect', 'existing'].includes(action) ||
    (options.length && (options.length !== 2 || !['--replace', '--request'].includes(options[0]))))
  throw new Error('Expected workspace, Site origin, and prepare, connect or existing.')
const physical = realpathSync.native(workspace)
const windows = process.platform === 'win32'
if (windows && physical.toLowerCase() !== resolve(workspace).toLowerCase())
  throw new Error('Use the physical workspace path.')
const { engine, path } = await prepare({ project: join(import.meta.dirname, '../../app') })
// A terminal handoff is hidden before the caller sends anything. Give Godot a
// pipe even on Windows, where a console and a redirected handle differ.
let input
if (action === 'connect' && process.stdin.isTTY) {
  input = await new Promise((resolve, reject) => {
    let value = ''
    process.stdin.setRawMode(true)
    process.stderr.write('Ready for private Site access on stdin (input is hidden).\n')
    process.stdin.setEncoding('utf8')
    function receive(chunk) {
      value += chunk
      if (!/[\r\n\x03]/.test(value) && value.length <= 2048) return
      process.stdin.off('data', receive)
      process.stdin.setRawMode(false)
      process.stdin.pause()
      if (!/^[!-~]{16,2048}\r?\n?$/.test(value) && !/^[!-~]{16,2048}\r$/.test(value)) return reject(new Error('Invalid input.'))
      resolve(value.trimEnd() + '\n')
    }
    process.stdin.on('data', receive)
  })
}
const temp = mkdtempSync(join(tmpdir(), 'peekpal-setup-'))
try {
  const history = join(homedir(), '.peekpal')
  const result = spawnSync(engine, ['--headless', '--path', path, '--script', join(import.meta.dirname, 'provision-sites.gd'),
    '--', slashes(physical), origin, windows ? 'windows' : String(process.getuid()), action, ...options,
    '--history-home', slashes(windows && existsSync(history) ? realpathSync.native(history) : history)], {
    env: { ...process.env, ...equip(path, temp) }, input, stdio: [input ? 'pipe' : 'inherit', 'inherit', 'inherit'], windowsHide: true, timeout: 60000,
  })
  if (result.error) throw result.error
  process.exitCode = result.status ?? 1
} finally {
  rmSync(temp, { recursive: true, force: true, maxRetries: 3 })
}
