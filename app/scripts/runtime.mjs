// Platform cache, window identity and native helpers for PeekPal launchers.
import { spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { existsSync, readFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'

const win = process.platform === 'win32'

// Keep stdout available for the launch result.
const steps = {
  checking: 'Checking Godot', waiting: 'Waiting for Godot setup',
  downloading: 'Downloading Godot', verifying: 'Verifying Godot',
  importing: 'Importing assets', graphics: 'Loading graphics'
}
export function progress(phase) {
  if (Object.hasOwn(steps, phase)) console.error('PeekPal · ' + steps[phase] + '…')
}

export function cache() {
  if (!win) return join(homedir(), 'Library/Caches/PeekPal')
  if (!process.env.LOCALAPPDATA) throw new Error('LOCALAPPDATA is not set.')
  return join(process.env.LOCALAPPDATA, 'PeekPal')
}

// The viewer compares paths with forward slashes.
export const slashes = path => win ? path.replace(/\\/g, '/') : path

// The same key owns the launch lock, the running viewer and its saved window state.
export function windowId(project, codex, claude) {
  const parts = [project, codex, claude].map(slashes)
  const key = win ? parts.join('\0').toLowerCase() : parts.slice(0, process.env.CLAUDE_CONFIG_DIR ? 3 : 2).join('\0')
  const hash = createHash('sha256').update(key).digest('hex')
  return win ? hash.toUpperCase().slice(0, 32) : hash
}

// On Windows the viewer reads file owners and links through a small helper.
export function equip(folder, dir = folder) {
  if (!win) return {}
  const { SystemRoot, ProgramFiles, LOCALAPPDATA } = process.env
  // The app copy is shared. Build under the window lock, outside that copy.
  const source = join(folder, 'inventory.cs')
  const hash = createHash('sha256').update(readFileSync(source)).digest('hex')
  const helper = join(dir, 'inventory-' + hash + '.exe')
  if (!existsSync(helper)) {
    const { status, stdout, error } = spawnSync(join(SystemRoot, 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'),
      ['/nologo', '/target:exe', '/out:' + helper, 'inventory.cs'], { cwd: folder, encoding: 'utf8', windowsHide: true })
    if (status !== 0) throw new Error('Could not build the Windows session reader. ' + (stdout || error?.message || '').trim())
  }
  // Only an installed Git. The PATH can hold a program from the project.
  const git = [[ProgramFiles, 'Git'], [LOCALAPPDATA, 'Programs/Git']].filter(([root]) => root)
    .map(([root, name]) => join(root, name, 'cmd/git.exe')).find(existsSync)
  return { LC_ALL: 'C', GIT_NO_LAZY_FETCH: '1', GIT_TERMINAL_PROMPT: '0', PEEKPAL_NODE: process.execPath, PEEKPAL_INVENTORY: helper, PEEKPAL_GIT: git ?? '' }
}
