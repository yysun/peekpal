// Shared by the CLI and the detached viewer. Never run a project's setup script.
import { lstatSync, mkdirSync, readdirSync, readFileSync, realpathSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { homedir } from 'node:os'
import { basename, dirname, isAbsolute, join } from 'node:path'
import { addToDesktop, desktopFolder, launch } from './desktop.mjs'

const command = 'npx ' + launch
const stat = path => lstatSync(path, { throwIfNoEntry: false })

function directory(root, ...parts) {
  let dir = root
  for (const part of parts) {
    dir = join(dir, part)
    const info = stat(dir)
    if (!info) mkdirSync(dir)
    else if (!info.isDirectory()) throw Error('Expected a directory without links at ' + dir)
  }
  return dir
}

// Linked worktrees have a .git file. Outside Git, PeekPal watches the exact folder.
function projectRoot(project) {
  if (!isAbsolute(project)) throw Error('Open PeekPal in a project first.')
  const folder = realpathSync.native(project)
  if (folder === desktopFolder()) throw Error('Start a task in your project before adding its Codex shortcut.')
  for (let dir = folder; dirname(dir) !== dir; dir = dirname(dir)) {
    if (stat(join(dir, '.git'))) return dir
  }
  return folder
}

function addToCodex(project) {
  const { parse, stringify } = createRequire(import.meta.url)('smol-toml')
  const root = projectRoot(project)
  const dir = directory(root, '.codex', 'environments')
  const names = readdirSync(dir).filter(name => /\.toml$/i.test(name))
  if (names.length > 1) throw Error('Multiple Codex environments. Add PeekPal to the active one manually in ' + dir)
  const file = join(dir, names[0] ?? 'environment.toml')
  const info = stat(file)
  if (info && (!info.isFile() || info.nlink !== 1)) throw Error('Expected an unlinked regular file at ' + file)
  const original = info ? readFileSync(file, 'utf8') : ''
  const source = original.replace(/^\uFEFF/, '')
  let actions
  try { actions = parse(source).actions ?? [] }
  catch { throw Error('Fix the invalid TOML in ' + file + ' and retry.') }
  if (!Array.isArray(actions)) throw Error('Expected an actions list in ' + file)
  for (const action of actions) {
    if (action.name?.toLowerCase() !== 'peekpal') continue
    if ([command, 'npx --yes "github:yysun/peekpal"', 'npx "github:yysun/peekpal"'].includes(action.command)) {
      return 'PeekPal is already configured in ' + file
    }
    throw Error('An action named PeekPal already has a different command in ' + file)
  }

  // Validate the full document before appending. Preserve comments, setup and line endings.
  const header = source.trim() ? '' : stringify({ version: 1, name: basename(root), setup: { script: '' } })
  const block = stringify({ actions: [{ name: 'PeekPal', icon: 'run', command }] })
  const prefix = header ? header.trimEnd() + '\n\n' : original.endsWith('\n') ? '\n' : '\n\n'
  const addition = (prefix + block.trimEnd() + '\n').replace(/\n/g, original.includes('\r\n') ? '\r\n' : '\n')
  try { parse(source + addition) }
  catch { throw Error('Could not append a Run action. Add PeekPal manually in ' + file) }
  writeFileSync(file, addition, { flag: info ? 'a' : 'wx' })
  return 'Added Run → PeekPal to ' + file
}

const skill = `---
name: peekpal
description: Open PeekPal to watch Codex and Claude Code activity in the current project.
disable-model-invocation: true
---

Run this command in the current project's working directory using the Bash tool with run_in_background set to true.

\`\`\`sh
${command}
\`\`\`

Report any immediate launch error. Do not wait for the window to close or change project settings.
`

function addToClaude(config = process.env.CLAUDE_CONFIG_DIR || join(homedir(), '.claude')) {
  if (!isAbsolute(config)) throw Error('CLAUDE_CONFIG_DIR must be an absolute path.')
  const legacy = join(config, 'commands', 'peekpal.md')
  if (stat(legacy)) throw Error('A /peekpal command already exists at ' + legacy)
  mkdirSync(config, { recursive: true })
  const file = join(directory(config, 'skills', 'peekpal'), 'SKILL.md')
  const info = stat(file)
  if (info) {
    if (info.isFile() && readFileSync(file, 'utf8').replaceAll('\r\n', '\n') === skill) {
      return '/peekpal is already installed at ' + file
    }
    throw Error('A different /peekpal skill already exists at ' + file)
  }
  writeFileSync(file, skill, { flag: 'wx' })
  return 'Installed /peekpal at ' + file
}

export function addShortcut(target, project, claudeHome) {
  switch (target) {
    case 'codex': return addToCodex(project)
    case 'claude': return addToClaude(claudeHome)
    case 'desktop': return addToDesktop()
    default: throw Error('Choose Codex, Claude Code or Desktop.')
  }
}

// Settings passes the currently selected folder and the session home from the launcher.
if (process.argv[1] && realpathSync.native(process.argv[1]) === import.meta.filename) {
  try {
    console.log(addShortcut(...process.argv.slice(2)))
  } catch (error) {
    console.log(error.message.split(/\r?\n/)[0])
    process.exitCode = 1
  }
}
