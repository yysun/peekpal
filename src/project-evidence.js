import { execFile } from 'node:child_process'
import { closeSync, constants, fstatSync, lstatSync, openSync, readdirSync, readSync, realpathSync } from 'node:fs'
import { resolve, sep } from 'node:path'

const KiB = 1024
const documentFile = /\.(?:md|markdown|mdx|rst|adoc|txt)$/i
const overview = /^(?:readme|agents|changelog|contributing)(?:\.(?:md|markdown|mdx|rst|adoc|txt))?$/i
const sourceFile = /\.(?:c|cpp|cs|css|go|h|html|java|js|jsx|mjs|php|py|rb|rs|sh|sql|swift|ts|tsx|vue)$/i
const projectManifest = /(?:^|\/)(?:package\.json|pyproject\.toml|Cargo\.toml|go\.mod|[^/]+\.schema\.json)$/i

function isDocument(path) {
  return overview.test(path) || (documentFile.test(path) &&
    (!path.includes('/') || /(?:^|\/)\.?(?:docs?|specs?)\//i.test(path)))
}

function hasFileEvidence(path) {
  return isDocument(path) || sourceFile.test(path) || projectManifest.test(path)
}

function git(project, args, maxBuffer = 128 * KiB, paths = ['.']) {
  return new Promise(resolve => {
    execFile('git', ['--no-optional-locks', '--literal-pathspecs', ...args, '--', ...paths],
      { cwd: project, timeout: 2000, maxBuffer, encoding: 'buffer' },
      (error, stdout) => resolve({ error, stdout }))
  })
}

async function gitText(project, ...args) {
  const { error, stdout } = await git(project, args)
  return error ? null : stdout.toString('utf8')
}

async function patch(project, args, { paths, limit = 64 * KiB } = {}) {
  const { error, stdout } = await git(project, ['diff', '--patch', '--relative', '--no-renames', '--no-color',
    '--no-ext-diff', '--no-textconv', '--submodule=short', ...args], limit, paths)
  if (error && error.code !== 'ERR_CHILD_PROCESS_STDIO_MAXBUFFER') return null
  const shortened = Boolean(error)
  const text = new TextDecoder().decode(stdout, { stream: shortened })
  return { text, shortened }
}

function localFile(project, path) {
  try {
    const absolute = resolve(project, path)
    if (!absolute.startsWith(project + sep) || realpathSync(absolute) !== absolute) return null
    const stat = lstatSync(absolute)
    return stat.isFile() ? { path, absolute, modified: stat.mtimeMs } : null
  } catch {
    return null
  }
}

function readExcerpt(absolute, limit) {
  const fd = openSync(absolute, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    if (!fstatSync(fd).isFile()) return null
    const bytes = Buffer.alloc(limit + 1)
    const length = readSync(fd, bytes, 0, bytes.length, 0)
    const shortened = length > limit
    const chunk = bytes.subarray(0, Math.min(length, limit))
    if (chunk.includes(0)) return null
    const text = new TextDecoder('utf-8', { fatal: true }).decode(chunk, { stream: shortened })
    return { text, shortened }
  } finally {
    closeSync(fd)
  }
}

function collectFiles(project, paths, budget, count) {
  const files = paths.map(path => localFile(project, path)).filter(Boolean)
    .sort((a, b) => Number(overview.test(b.path)) - Number(overview.test(a.path)) ||
      b.modified - a.modified || a.path.localeCompare(b.path))
  const entries = []
  for (const file of files) {
    if (entries.length === count || budget <= 0) break
    try {
      const excerpt = readExcerpt(file.absolute, Math.min(budget, 8 * KiB))
      if (!excerpt) continue
      entries.push({ path: file.path, ...excerpt })
      budget -= Buffer.byteLength(excerpt.text)
    } catch {
      // The file may have disappeared or changed while gathering evidence.
    }
  }
  return { entries, omitted: paths.length - entries.length }
}

export async function readProjectEvidence(project) {
  const [status, untrackedPaths, trackedPaths, log, stagedDiff, unstagedDiff] = await Promise.all([
    gitText(project, 'status', '--porcelain=v1', '--untracked-files=normal'),
    gitText(project, 'ls-files', '--others', '--exclude-standard', '-z'),
    gitText(project, 'ls-files', '--cached', '-z'),
    gitText(project, 'log', '-5', '--format=%h %s'),
    patch(project, ['--cached']),
    patch(project, []),
  ])
  const changes = status?.trimEnd().split('\n').filter(Boolean) ?? null
  const untracked = untrackedPaths?.split('\0').filter(Boolean) ?? []
  const tracked = trackedPaths?.split('\0').filter(Boolean) ?? readdirSync(project)
  const docs = [...new Set([...tracked, ...untracked])].filter(isDocument)
  const newSources = untracked.filter(path => !isDocument(path) && sourceFile.test(path))
  return {
    workingTree: changes?.slice(0, 40) ?? null,
    workingTreeEntriesOmitted: changes === null ? null : Math.max(0, changes.length - 40),
    recentCommits: log?.trimEnd() ?? null,
    stagedDiff,
    unstagedDiff,
    projectDocuments: { ...collectFiles(project, docs, 48 * KiB, 20),
      discoveryIncomplete: trackedPaths === null || untrackedPaths === null },
    untrackedSources: { ...collectFiles(project, newSources, 16 * KiB, 8),
      discoveryIncomplete: untrackedPaths === null },
  }
}

async function diffOverview(project, ...args) {
  const text = await gitText(project, 'diff', '--numstat', '-z', '--relative', '--no-renames',
    '--no-ext-diff', '--no-textconv', ...args)
  return text?.split('\0').filter(Boolean).map(line => {
    const [, added, deleted, path] = /^(\d+|-)\t(\d+|-)\t([\s\S]+)$/.exec(line) ?? []
    return { path, added, deleted }
  }).filter(entry => entry.path) ?? null
}

export async function readProjectOverview(project) {
  const [status, tracked, untracked, recentCommits, staged, unstaged] = await Promise.all([
    gitText(project, 'status', '--porcelain=v1', '--untracked-files=all'),
    gitText(project, 'ls-files', '--cached', '-z'),
    gitText(project, 'ls-files', '--others', '--exclude-standard', '-z'),
    gitText(project, 'log', '-3', '--format=%h %s'),
    diffOverview(project, '--cached'),
    diffOverview(project),
  ])
  const current = untracked?.split('\0').filter(Boolean) ?? []
  const docs = [...new Set([...(tracked?.split('\0') ?? readdirSync(project)), ...current])]
    .filter(isDocument).sort((a, b) => Number(overview.test(b)) - Number(overview.test(a)) || a.localeCompare(b))
  const changedPaths = [...(staged ?? []), ...(unstaged ?? [])].map(entry => entry.path)
  const paths = new Set([...docs, ...current.filter(hasFileEvidence), ...changedPaths])
  const changes = status?.trimEnd().split('\n').filter(Boolean) ?? null
  const overviewDocument = docs.find(path => /^readme(?:\.|$)/i.test(path))
  return { paths, evidence: {
    workingTree: changes?.slice(0, 40) ?? null,
    workingTreeEntriesOmitted: changes === null ? null : Math.max(0, changes.length - 40),
    recentCommits: recentCommits?.trimEnd() ?? null,
    stagedChanges: staged?.slice(0, 30) ?? null,
    unstagedChanges: unstaged?.slice(0, 30) ?? null,
    changesOmitted: Math.max(0, (staged?.length ?? 0) - 30) + Math.max(0, (unstaged?.length ?? 0) - 30),
    projectDocuments: { paths: docs.slice(0, 40), omitted: Math.max(0, docs.length - 40),
      discoveryIncomplete: tracked === null || untracked === null,
      overview: overviewDocument ? collectFiles(project, [overviewDocument], KiB, 1).entries[0] : undefined },
  } }
}

export async function readProjectFiles(project, paths) {
  const [stagedDiff, unstagedDiff] = await Promise.all([
    patch(project, ['--cached'], { paths, limit: 10 * KiB }),
    patch(project, [], { paths, limit: 10 * KiB }),
  ])
  return { stagedDiff, unstagedDiff, files: collectFiles(project, paths.filter(hasFileEvidence), 12 * KiB, paths.length) }
}
