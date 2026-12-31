// Run the app on the selected project, from a copy, as Godot writes imported assets beside the sources.
// It reads the chats itself and opens the view last picked in its menu.
import { createHash } from 'node:crypto'
import { importAssets } from './dev-imports.mjs'
import { execFileSync, spawnSync } from 'node:child_process'
import { cpSync, existsSync, mkdtempSync, readdirSync, realpathSync, rmSync, statSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join, resolve } from 'node:path'
import { cache, equip, slashes, windowId } from '../app/scripts/runtime.mjs'
import { restartOnSave } from '../tools/restart.mjs'
import { resolveEngine } from 'godotpal'
import { splash } from '../app/scripts/splash.mjs'

const source = join(import.meta.dirname, '../app')

const extra = process.argv.slice(2), at = extra.indexOf('--view')
const view = at < 0 ? '' : extra.splice(at, 2)[1] ?? ''
// npm runs scripts at the package root even when invoked from a subfolder.
const cwd = process.env.npm_lifecycle_event === 'dev:godot' ? process.env.INIT_CWD || process.cwd() : process.cwd()
const index = extra.findIndex(arg => arg === '--project' || arg.startsWith('--project='))
let project = cwd
if (index >= 0) {
  const [flag, value] = extra.splice(index, extra[index] === '--project' ? 2 : 1)
  const folder = flag === '--project' ? value : flag.slice('--project='.length)
  project = resolve(cwd, folder || '')
  if (!folder || folder.startsWith('--') || !statSync(project, { throwIfNoEntry: false })?.isDirectory()) {
    console.error('[dev:godot] --project requires an existing directory' + (folder ? ': ' + folder : ''))
    process.exit(1)
  }
}
const visible = !extra.includes('--headless') && !extra.includes('--no-window') && !extra.includes('headless')
let ui = visible ? splash() : null
const godot = process.env.GODOT || await resolveEngine(undefined, ui?.update)
const imports = join(cache(), 'dev', createHash('sha256').update(source).digest('hex').slice(0, 16))
const stage = mkdtempSync(join(tmpdir(), 'peekpal-dev-'))
const logIndex = extra.indexOf('--log-file')
const log = logIndex < 0 ? join(stage, 'startup.log') : extra[logIndex + 1]
if (visible && logIndex < 0) extra.push('--log-file', log)
process.on('exit', () => rmSync(stage, { recursive: true, force: true }))
// Match live.mjs. The reader needs forward
// slashes for its inventory checks, including when a home does not exist yet.
function home(path, fallback) {
  const dir = resolve(path || join(homedir(), fallback))
  return slashes(existsSync(dir) ? realpathSync.native(dir) : dir)
}

function runImport() {
  ui?.update('importing')
  const { error, status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', stage, '--import'], { encoding: 'utf8', windowsHide: true })
  if (error) throw error
  if (status !== 0) throw new Error('Godot import failed. ' + stderr)
  const problems = (stdout + stderr).split('\n').filter(line => line.includes('ERROR:'))
  if (problems.length) console.error('[dev:godot] Import reported:\n' + problems.join('\n'))
  return problems.length === 0
}

function prepare() {
  if (visible) ui ??= splash()
  for (const name of readdirSync(stage)) rmSync(join(stage, name), { recursive: true, force: true, maxRetries: 5, retryDelay: 200 })
  cpSync(source, stage, { recursive: true, filter: from => !/[\\/](\.godot|\.DS_Store)$/.test(from) })
  const version = execFileSync(godot, ['--version'], { encoding: 'utf8', windowsHide: true }).trim()
  importAssets(stage, imports, [godot, version], runImport)
  Object.assign(process.env, equip(stage))
  ui?.update('graphics')
}

const workspace = slashes(realpathSync.native(project))
const codex = home(process.env.CODEX_HOME, '.codex'), claude = home(process.env.CLAUDE_CONFIG_DIR, '.claude')
restartOnSave({ label: '[dev:godot]', root: source, program: godot, prepare,
  onStart(pid) { ui?.graphics(log, pid) },
  onExit() { ui?.close(); ui = null },
  args: ['--path', stage, ...extra, '--', '--project=' + workspace, '--view=' + view,
    '--codex-home=' + codex, '--claude-home=' + claude, '--window-id=' + windowId(workspace, codex, claude),
    ...(process.platform === 'win32' && index < 0 ? ['--resume-story=on'] : []),
    '--history-home=' + home(null, '.peekpal'), '--voice-home=' + slashes(join(homedir(), '.local/share/peekpal')),
    '--messages=' + ({ 1: 'on', 0: 'off' }[process.env.PEEKPAL_SHOW_MESSAGES] ?? 'auto')] })
