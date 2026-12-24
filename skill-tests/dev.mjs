// Run the skill on the project in this folder, from a copy, as Godot writes imported assets beside the sources.
// It reads the chats itself and opens the view last picked in its menu.
import { spawnSync } from 'node:child_process'
import { cpSync, existsSync, mkdtempSync, readdirSync, realpathSync, rmSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join } from 'node:path'
import { equip, slashes } from '../skills/peekpal/scripts/runtime.mjs'
import { restartOnSave } from '../tools/restart.mjs'
import { godot, source } from './skill.js'

const extra = process.argv.slice(2), at = extra.indexOf('--view')
const view = at < 0 ? '' : extra.splice(at, 2)[1] ?? ''
const stage = mkdtempSync(join(tmpdir(), 'peekpal-dev-'))
process.on('exit', () => rmSync(stage, { recursive: true, force: true }))
const home = (path, fallback) => { const dir = path || join(homedir(), fallback); return slashes(existsSync(dir) ? realpathSync.native(dir) : dir) }

// Bring the copy up to date. The import is quick when no asset changed.
function prepare() {
  for (const name of readdirSync(stage)) if (name !== '.godot') rmSync(join(stage, name), { recursive: true, force: true, maxRetries: 5, retryDelay: 200 })
  cpSync(source, stage, { recursive: true, filter: from => !/[\\/](\.godot|\.DS_Store)$/.test(from) })
  const { error, stdout, stderr } = spawnSync(godot, ['--headless', '--path', stage, '--import'], { encoding: 'utf8' })
  if (error) throw error
  const problems = (stdout + stderr).split('\n').filter(line => line.includes('ERROR:'))
  if (problems.length) console.error('[dev:godot] Import reported:\n' + problems.join('\n'))
  Object.assign(process.env, equip(stage))
}

restartOnSave({ label: '[dev:godot]', root: source, program: godot, prepare,
  args: ['--path', stage, ...extra, '--', '--project=' + slashes(realpathSync.native(process.cwd())), '--view=' + view,
    '--codex-home=' + home(process.env.CODEX_HOME, '.codex'), '--claude-home=' + home(process.env.CLAUDE_CONFIG_DIR, '.claude'),
    '--messages=' + ({ 1: 'on', 0: 'off' }[process.env.PEEKPAL_SHOW_MESSAGES] ?? 'auto')] })
