// Report what changed in the project's Git folder since the last report, as totals only.
// The totals cover everyone's work, because Git cannot say which chat made a change.
import { git } from './project-evidence.js'

const options = ['--shortstat', '--no-renames', '--no-ext-diff', '--no-textconv']
const nothing = { files: 0, added: 0, deleted: 0 }

// An install can add thousands of untracked files, so allow far more output than an excerpt needs.
async function gitText(project, ...args) {
  const { error, stdout } = await git(project, args, 16 * 1024 * 1024)
  return error ? null : stdout.toString('utf8')
}

function totals(text) {
  const count = pattern => Number(pattern.exec(text)?.[1] ?? 0)
  return { files: count(/(\d+) files? changed/), added: count(/(\d+) insertion/), deleted: count(/(\d+) deletion/) }
}

async function read(project) {
  const [head, changes, untracked] = await Promise.all([
    gitText(project, 'log', '-1', '--format=%H'),
    gitText(project, 'diff', ...options, 'HEAD'),
    gitText(project, 'ls-files', '--others', '--exclude-standard', '-z'),
  ])
  if (!head || changes === null) return null
  // Tracked work is still worth reporting when the untracked list is too long or too slow.
  return { head: head.trim(), uncommitted: totals(changes), untracked: untracked === null ? null : untracked.split('\0').length - 1 }
}

export function createGitReports(project) {
  let last
  let queue = read(project).then(state => { last = state })

  async function compare() {
    const next = await read(project)
    if (!next) return null
    const previous = last
    last = next
    if (!previous) return null
    let commits = 0
    let committed = nothing
    if (next.head !== previous.head) {
      const [removed, added] = (await gitText(project, 'rev-list', '--left-right', '--count',
        previous.head + '...' + next.head) ?? '').trim().split(/\s+/).map(Number)
      // An amended commit or another branch is not new work, so only a straight advance counts.
      if (removed === 0 && added > 0) {
        commits = added
        committed = totals(await gitText(project, 'diff', ...options, previous.head, next.head))
      }
    }
    const { uncommitted, untracked } = next
    if (!commits && untracked === previous.untracked &&
        JSON.stringify(uncommitted) === JSON.stringify(previous.uncommitted)) return null
    return { commits, committed, uncommitted, untracked }
  }

  // Reports run one after another, so two turns ending together cannot count a commit twice.
  return () => {
    const report = queue.then(compare)
    queue = report.catch(() => {})
    return report
  }
}
