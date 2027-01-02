// Run only the tests that the changed files need. The table below is the policy: one row per kind of change.
//   npm test                    uncommitted changes, plus the branch's commits (on main: the last commit if nothing is uncommitted)
//   npm test -- --since 5.1.0   everything since a tag or commit
//   npm test -- --list          show the choice without running it
import { execFileSync, spawnSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { availableParallelism } from 'node:os'
import { basename, join } from 'node:path'
import { parseArgs } from 'node:util'

const root = join(import.meta.dirname, '..')
const tests = (dir, skip) => readdirSync(join(root, dir)).filter(name => name.endsWith('.test.mjs') && name !== skip).map(name => dir + '/' + name)
const own = names => names.split(' ').map(name => `tests/${name}.test.mjs`)

const E2E = ['tests/e2e.mjs']
const APP = [...tests('tests'), ...E2E]
const PHONE = [...own('pairing phone-settings phone-voice'), 'web/relay/tests/phone.test.mjs']
const LINK = ['web/viewer/tests/relay.test.mjs'] // The Mac, the relay and the web page together.
const PAGE = tests('web/viewer/tests', 'relay.test.mjs')
const RELAY = [...tests('web/relay/tests'), ...LINK]

// The first matching row decides. A file that matches none runs every app test.
export const rules = [
  ['release', /^tools\/release\.mjs$|^\.github\/workflows\/release-checks\.yml$/, own('release run')],
  ['Codex toolbar', /^\.codex\/environments\/.*\.toml$/, own('launch')],
  ['app package', /^(package(-lock)?\.json|app\/(icon.*|splash)\.png|app\/LICENSE|app\/common\/local-update\.md)$/, own('package')],
  ['shortcuts', /^app\/scripts\/(shortcuts\.mjs|desktop\.mjs|peekpal\.ico)$/, own('shortcuts settings package')],
  ['startup', /^(app\/scripts\/(runtime|live)\.mjs|tools\/restart\.mjs)$/, own('launch package dev windows views shortcuts')],
  ['docs and design', /\.md$|^(\.docs|docs|design|skills|tools)\/|(^|\/)(LICENSE|\.gitignore)$/, []],

  ['phone discovery', /^app\/common\/iphone\/advertise\.mjs$/, own('pairing package')],
  ['launcher', /^app\/scripts\/.*\.mjs$/, own('launch package views windows shortcuts')],
  ['voice server', /^app\/scripts\//, own('voice-server speech qwen-windows')],
  ['Windows', /^app\/(inventory\.cs|common\/windows\.gd)$/, own('windows reader projects')],

  ['other views', /^app\/(kart|voyage|live-type|(kart|voyage|type)_view\.gd)/, [...own('readback views settings'), ...E2E]],
  ['phone controls', /^app\/plane\/phone_/, PHONE],
  ['plane sounds', /^app\/plane\/(music\.gd|.*\.ogg)$/, [...own('plane package viewer phone-voice'), ...PAGE]],
  ['plane data the web page shares', /^app\/plane\/(land|cities|modes|crosswind|stunts|engine|cues)\.gd$/, [...own('plane settings'), ...PAGE, ...LINK]],
  ['plane scene', /^app\/plane(_view\.gd|\/(main|plane|pops|speaker)\.gd)$/, [...own('readback log plane views viewer phone-settings phone-voice'), ...LINK, ...E2E]],
  ['plane looks', /^app\/plane\//, own('plane views settings phone-settings phone-voice')],

  ['phone link', /^(app\/common\/iphone\/|experiments\/iphone\/.*\.(gd|sh|py)$)/, [...PHONE, ...own('settings plane'), ...LINK]],
  ['phone build files', /^experiments\/iphone\//, []],
  ['sharing', /^app\/common\/(sites|relay)/, [...RELAY, ...own('settings projects')]],
  ['agent logs', /^app\/common\/(agent_log|claude_log|codex_log|usage|rates|tool_label)\./, own('headline-parity shared-speech readback reader log claude-story viewer projects plane')],
  ['sessions and commits', /^app\/common\/(session|checkouts|commit_watch|project_turns|project_lock)\.gd$/, [...own('headline-parity shared-speech readback reader log viewer projects story'), ...E2E]],
  ['stories', /^app\/common\/story/, own('headline-parity shared-speech readback story story-server replay-headlines claude-story question choice speech spoken-delivery')],
  ['speech', /^app\/common\/(speech|served_voice|streamed_sound|voices)\.gd$/, [...own('headline-parity shared-speech readback speech qwen-windows spoken-delivery phone-voice settings plane'), ...LINK]],
  ['settings', /^app\/common\/(settings|settings_screen|model_picker|choice|saved_file)\.gd$/, [...own('settings shortcuts readback log choice story-server projects views plane speech phone-settings phone-voice'), ...RELAY]],
  ['replay and status', /^app\/common\/(replay|status)\.gd$/, own('viewer replay-headlines speech plane views settings log phone-settings phone-voice')],
  ['shared drawing', /^app\/common\/(activity|pulse|controls|chase|solid_text|word)\./, [...own('plane views viewer reader spoken-delivery'), ...E2E]],

  ['relay', /^web\/relay\//, [...RELAY, 'web/viewer/tests/audio.test.mjs']],
  ['web page', /^web\/viewer\//, [...PAGE, ...LINK]],
  ['publishing', /^\.github\//, ['web/viewer/tests/pages.test.mjs']],
]

const everyTest = [...new Set([...APP, ...PAGE, ...RELAY])]
const helpers = [...readdirSync(join(root, 'tests')).map(name => 'tests/' + name),
  ...['web/viewer/tests', 'web/relay/tests'].flatMap(dir => readdirSync(join(root, dir)).map(name => dir + '/' + name))]
  .filter(name => /\.(mjs|js|gd)$/.test(name) && !/^tests\/run\./.test(name))

// A test runs when it changes, and when something it names changes: a Godot script, a helper or a fixture.
function users(file, seen = new Set()) {
  if (seen.has(file)) return seen
  seen.add(file)
  for (const other of helpers) if (readFileSync(join(root, other), 'utf8').includes(basename(file))) users(other, seen)
  return seen
}

export function choose(files) {
  const rows = new Map()
  const add = (kind, chosen) => rows.set(kind, new Set([...rows.get(kind) ?? [], ...chosen]))
  for (const file of files) {
    if (file === 'tests/run.mjs' || file === 'tests/run.test.mjs') add('test selection', own('run'))
    else if (/^(web\/(viewer|relay)\/)?tests\//.test(file)) add('tests', [...users(file)].filter(name => everyTest.includes(name)))
    else {
      const [kind, , chosen] = rules.find(([, match]) => match.test(file)) ?? ['shared by everything: ' + file, , APP]
      add(kind, chosen)
    }
  }
  return rows
}

function changed(since) {
  const git = (...args) => execFileSync('git', args, { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] }).trim()
  const names = (...args) => git(...args).split('\n').filter(Boolean)
  const diff = from => names('-c', 'core.quotePath=false', 'diff', '--name-only', '--no-renames', from)
  const fresh = names('-c', 'core.quotePath=false', 'ls-files', '--others', '--exclude-standard')
  if (since) return ['since ' + since, [...diff(git('merge-base', since, 'HEAD')), ...fresh]]
  if (git('branch', '--show-current') !== 'main') {
    const from = git('merge-base', 'main', 'HEAD')
    if (from !== git('rev-parse', 'HEAD')) return ['on this branch', [...diff(from), ...fresh]]
  }
  const open = [...diff('HEAD'), ...fresh]
  return open.length ? ['not committed yet', open] : ['in the last commit', diff('HEAD^1')]
}

async function main() {
  const { values } = parseArgs({ options: { all: { type: 'boolean' }, since: { type: 'string' }, list: { type: 'boolean' } } })
  const [scope, files] = values.all ? ['full release', []] : changed(values.since)
  const rows = values.all ? new Map([[scope, new Set(everyTest)]]) : choose(files)
  const chosen = [...new Set([...rows.values()].flatMap(set => [...set]))].sort()
  if (!values.all) console.log(`${files.length} changed files ${scope}`)
  for (const [kind, set] of rows) console.log(`  ${kind}: ${[...set].map(name => name.replace(/\.test\.mjs$/, '')).join(', ') || 'no tests'}`)
  if (files.some(file => /minimize/.test(file) || file === 'app/common/host.gd')) console.log('If window drawing changed, also run npm run test:minimize. It opens a window.')
  if (!chosen.length) return console.log('No tests needed.')
  console.log(`Running ${chosen.length} of ${everyTest.length} test files.`)
  if (values.list) return

  const run = (command, args) => {
    const { status, error } = spawnSync(command, args, { cwd: root, stdio: 'inherit' })
    if (error) throw error
    if (status !== 0) process.exit(status ?? 1)
  }
  for (const dir of ['web/viewer', 'web/relay']) if (chosen.some(name => name.startsWith('web/')) && !existsSync(join(root, dir, 'node_modules'))) {
    console.error(`These changes need the web tests. Run npm ci --prefix ${dir} first.`)
    process.exit(1)
  }
  if (chosen.some(name => name.startsWith('web/viewer/'))) run(process.execPath, ['web/viewer/build.mjs', '--pages'])
  // Each Windows viewer also starts inventory processes. Leave room for the
  // audio mixer and loopback servers when many Godot imports start together.
  const workers = process.platform === 'win32' ? (process.env.GITHUB_ACTIONS === 'true' ? 2 : 6) : 4
  const limit = (values.all || process.platform === 'win32') && availableParallelism() > workers + 1 ? ['--test-concurrency=' + workers] : []
  const args = ['--test', ...limit, ...chosen]
  // Import once per invocation. The worker processes still get separate homes,
  // logs and sessions. Tests that modify assets use their own installs.
  if (!chosen.some(file => /\b(importedApp|installed)\(/.test(readFileSync(join(root, file), 'utf8'))))
    return run(process.execPath, args)

  const { prepareApp } = await import('./godot.js')
  const { storyHome } = await import('./story-home.js')
  const cleanup = []
  try {
    const { home, env } = storyHome({ after: fn => cleanup.push(fn) })
    const app = prepareApp(home, env)
    console.log('Sharing one Godot import across compatible tests.')
    const { status, error } = spawnSync(process.execPath, args, {
      cwd: root, stdio: 'inherit', env: { ...process.env, PEEKPAL_TEST_IMPORTED_APP: app }
    })
    if (error) throw error
    process.exitCode = status ?? 1
  } finally {
    for (const remove of cleanup) remove()
  }
}

if (process.argv[1] === import.meta.filename) await main()
