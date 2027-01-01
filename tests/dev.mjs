// Run the app on the selected project, from a copy, as Godot writes imported assets beside the sources.
// It reads the chats itself and opens the view last picked in its menu.
import { createRequire } from 'node:module'
import { createHash } from 'node:crypto'
import { importAssets } from './dev-imports.mjs'
import { execFileSync, spawnSync } from 'node:child_process'
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join, resolve } from 'node:path'
import { cache, equip, progress, slashes, windowId } from '../app/scripts/runtime.mjs'
import { restartOnSave } from '../tools/restart.mjs'
import { resolveEngine } from 'godotpal'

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
const report = visible ? progress : undefined
const godot = process.env.GODOT || await resolveEngine(undefined, report)
const imports = join(cache(), 'dev', createHash('sha256').update(source).digest('hex').slice(0, 16))
const run = mkdtempSync(join(tmpdir(), 'peekpal-dev-'))
const stage = join(run, 'app')
mkdirSync(stage)
const selection = join(run, 'private', 'window.json')
process.env.PEEKPAL_DEV_WINDOW = slashes(selection)
if (visible && !extra.includes('--log-file')) extra.push('--log-file', join(stage, 'startup.log'))
process.on('exit', () => rmSync(run, { recursive: true, force: true }))
// Match live.mjs. The reader needs forward
// slashes for its inventory checks, including when a home does not exist yet.
function home(path, fallback) {
  const dir = resolve(path || join(homedir(), fallback))
  return slashes(existsSync(dir) ? realpathSync.native(dir) : dir)
}

function runImport() {
  report?.('importing')
  const { error, status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', stage, '--import'], { encoding: 'utf8', windowsHide: true })
  if (error) throw error
  if (status !== 0) throw new Error('Godot import failed. ' + stderr)
  const problems = (stdout + stderr).split('\n').filter(line => line.includes('ERROR:'))
  if (problems.length) console.error('[dev:godot] Import reported:\n' + problems.join('\n'))
  return problems.length === 0
}

function prepare() {
  // Only a restart of this watcher can inherit its window. Never follow a
  // replacement symlink, or silently move a locked window to another folder.
  let folder = workspace
  if (existsSync(selection)) {
    const { project, locked } = JSON.parse(readFileSync(selection, 'utf8'))
    if (statSync(project, { throwIfNoEntry: false })?.isDirectory() && slashes(realpathSync.native(project)) === project) folder = project
    else if (locked) throw new Error('The locked project is unavailable. Start again in a trusted folder.')
  }
  args.length = 0
  args.push('--path', stage, ...extra, '--', '--project=' + folder, '--view=' + view, '--node=' + slashes(process.execPath),
    '--codex-home=' + codex, '--claude-home=' + claude, '--window-id=' + windowId(workspace, codex, claude),
    '--history-home=' + home(null, '.peekpal'), '--voice-home=' + slashes(join(homedir(), '.local/share/peekpal')),
    '--messages=' + ({ 1: 'on', 0: 'off' }[process.env.PEEKPAL_SHOW_MESSAGES] ?? 'auto'))
  if (process.platform === 'win32' && index < 0 && !existsSync(selection)) args.push('--resume-story=on')
  for (const name of readdirSync(stage)) rmSync(join(stage, name), { recursive: true, force: true, maxRetries: 5, retryDelay: 200 })
  cpSync(source, stage, { recursive: true, filter: from => !/[\\/](\.godot|\.DS_Store)$/.test(from) })
  cpSync(createRequire(import.meta.url).resolve('smol-toml'), join(run, 'node_modules/smol-toml/index.js'))
  // Use the dev host for the initial scene and subsequent project switches.
  cpSync(join(import.meta.dirname, 'dev-window.gd'), join(stage, 'dev-window.gd'))
  const scene = join(stage, 'main.tscn')
  writeFileSync(scene, readFileSync(scene, 'utf8').replace('res://common/host.gd', 'res://dev-window.gd'))
  const version = execFileSync(godot, ['--version'], { encoding: 'utf8', windowsHide: true }).trim()
  importAssets(stage, imports, [godot, version], runImport)
  Object.assign(process.env, equip(stage))
  report?.('graphics')
}

const workspace = slashes(realpathSync.native(project))
const codex = home(process.env.CODEX_HOME, '.codex'), claude = home(process.env.CLAUDE_CONFIG_DIR, '.claude')
const args = []
restartOnSave({ label: '[dev:godot]', root: source, program: godot, prepare, args })
