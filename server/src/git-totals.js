// Only aggregate counts leave this module. Git commits span linked worktrees,
// while the index and working copy belong to the selected project alone.
import { relative, sep } from 'node:path'
import { git } from './project-evidence.js'

const options = ['--shortstat', '--no-renames', '--no-ext-diff', '--no-textconv', '--no-color']
const nothing = { files: 0, added: 0, deleted: 0 }

async function gitText(project, args, scope) {
  const { error, stdout } = await git(project, args, 16 * 1024 * 1024, scope)
  return error ? null : stdout.toString('utf8')
}

function totals(text) {
  const count = pattern => Number(pattern.exec(text)?.[1] ?? 0)
  return { files: count(/(\d+) files? changed/), added: count(/(\d+) insertion/), deleted: count(/(\d+) deletion/) }
}

// Use the current checkout's object database for every comparison. Never
// run commands inside a linked checkout or read its index or files.
async function worktrees(project) {
  const text = await gitText(project, ['worktree', 'list', '--porcelain', '-z'], [])
  if (!text) return null
  const trees = new Map()
  for (const record of text.split('\0\0')) {
    const [path, head, ref, ...flags] = record.split('\0')
    if (!path.startsWith('worktree ') || !head?.startsWith('HEAD ') ||
        flags.some(field => field.startsWith('prunable'))) continue
    trees.set(path.slice(9), { tip: head.slice(5), ref })
  }
  return trees
}

async function workingCopy(project, trees) {
  const [changes, untracked] = await Promise.all([
    gitText(project, ['diff', ...options, 'HEAD']),
    gitText(project, ['ls-files', '--others', '--exclude-standard', '-z']),
  ])
  if (changes === null) return null
  // Git lists a nested worktree itself as an untracked directory.
  const nested = [...trees.keys()].map(path => relative(project, path).split(sep).join('/'))
    .filter(path => path && !path.startsWith('../')).map(path => path + '/')
  const files = untracked?.split('\0').filter(file => file && !nested.some(prefix => file.startsWith(prefix)))
  return { uncommitted: totals(changes), untracked: files?.length ?? null }
}

async function advances(project, previous, next) {
  const exclude = new Set()
  for (const { tip } of previous.values()) if (!/^0+$/.test(tip)) exclude.add('^' + tip)
  const committed = { ...nothing }
  let commits = 0
  for (const [path, { tip, ref }] of next) {
    const old = previous.get(path)
    // Establish a fresh baseline on discovery, checkout or rewritten history.
    if (!old || old.ref !== ref || exclude.has('^' + tip) || /^0+$/.test(old.tip)) continue
    const base = await gitText(project, ['merge-base', old.tip, tip], [])
    if (base?.trim() !== old.tip) continue
    const added = Number(await gitText(project, ['rev-list', '--count', tip, ...exclude], []))
    if (!(added > 0)) continue
    commits += added
    exclude.add('^' + tip)
    const diff = totals(await gitText(project, ['diff', ...options, old.tip, tip], []))
    for (const field of Object.keys(committed)) committed[field] += diff[field]
  }
  return { commits, committed }
}

export function createGitReports(project) {
  let last, local
  let queue = worktrees(project).then(async trees => {
    last = trees
    if (trees) local = await workingCopy(project, trees)
  })

  async function compare(commitsOnly) {
    const trees = await worktrees(project)
    if (!trees) return null
    const previous = last
    last = trees
    const delta = previous ? await advances(project, previous, trees) : { commits: 0, committed: nothing }
    // Idle polls only inspect refs. Keep large working-copy scans at turn end
    // or when a commit needs a complete git.changed payload.
    if (commitsOnly && !delta.commits) return null
    const before = local
    local = await workingCopy(project, trees)
    if (!delta.commits && (!local || !before || JSON.stringify(local) === JSON.stringify(before))) return null
    return { ...delta, ...(local ?? { uncommitted: nothing, untracked: null }) }
  }

  // Serialize the periodic poll and concurrent turn completions.
  return (commitsOnly = false) => {
    const report = queue.then(() => compare(commitsOnly))
    queue = report.catch(() => {})
    return report
  }
}
