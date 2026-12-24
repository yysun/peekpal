#!/usr/bin/env node
// The foreground server owns the temporary credential. Viewers in the same
// directory attach without passing secrets through command arguments.
import { createHash, randomBytes } from 'node:crypto'
import { once } from 'node:events'
import { constants, closeSync, fstatSync, openSync, readFileSync, realpathSync,
  renameSync, unlinkSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join, resolve } from 'node:path'
import { createActivity } from '../src/activity.js'
import { createGitReports } from '../src/git-totals.js'
import { createStoryFeed, host, port } from '../src/stream.js'
import { watch } from '../src/viewer.js'
import { createUsageHistory } from '../src/usage-history.js'
import { createStoryUpdates } from '../src/story-updates.js'
import { sessionFiles } from '../src/session-files.js'
import { startSessionWakeups } from '../src/session-wakeup.js'

const project = realpathSync(process.cwd())
const hash = createHash('sha256').update(project).digest('hex')
const suffix = port === 4321 ? '' : '-' + port
const file = join(tmpdir(), 'peekpal-' + process.getuid() + '-' + hash + suffix + '.key')

function readKey() {
  const fd = openSync(file, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    const s = fstatSync(fd)
    if (!s.isFile() || s.uid !== process.getuid() || s.nlink !== 1 || (s.mode & 0o077) || s.size !== 64) {
      throw new Error('Invalid credential')
    }
    const key = readFileSync(fd, 'utf8')
    if (!/^[a-f0-9]{64}$/.test(key)) throw new Error('Invalid credential')
    return key
  } finally {
    closeSync(fd)
  }
}

const homes = {
  codexHome: resolve(process.env.CODEX_HOME || join(homedir(), '.codex')),
  claudeHome: resolve(process.env.CLAUDE_CONFIG_DIR || join(homedir(), '.claude')),
}

async function saveUsage() {
  const { exportUsage } = await import('../src/usage-store.js')
  const { read, added, unreadable, unavailable, refused, mixed } = await exportUsage(homes)
  const notes = [read ? 'Read ' + read + ' new or changed chats and saved ' + added + ' events.' : 'No new or changed chats.']
  if (unreadable) notes.push(unreadable + ' rows could not be read.')
  if (unavailable) notes.push(unavailable + ' chats could not be read. The next export tries them again.')
  if (mixed) notes.push(mixed + ' Codex chats were skipped because their folder has chats from more than one account.')
  if (refused) notes.push(refused + ' Codex chats were skipped because they do not record who created them.')
  console.log(notes.join('\n'))
}

async function reportUsage() {
  const { openStore } = await import('../src/usage-store.js')
  const { usageReport } = await import('../src/usage-report.js')
  const db = openStore()
  try {
    process.stdout.write(usageReport(db))
  } finally {
    db.close()
  }
}

async function serve() {
  const { summarizeWithOllama } = await import('../src/ollama-story.js')
  let seen = await sessionFiles(homes)
  let sourceRevision = 0
  let stopped = false
  const key = randomBytes(32).toString('hex')
  const activity = createActivity(project, homes)
  const reportGit = createGitReports(project)
  const history = createUsageHistory(project, { onError: error => console.error('PeekPal history is incomplete. ' + error.message) })
  const feed = createStoryFeed(key, activity.active, history.read)
  // Pick up the last story, so a restart does not leave the screen empty or start it over.
  const store = await import('../src/usage-store.js')
  let story = null
  try {
    const db = store.openStore()
    try { story = store.storyAt(db, project) } finally { db.close() }
  } catch (error) {
    if (error.code !== 'ENOENT') console.error('PeekPal cannot read the last story. ' + error.message)
  }
  if (story) feed.publish({ sourceRevision: 0, markdown: story })
  const updates = createStoryUpdates({
    story,
    summarize: (candidate, previous, signal) => summarizeWithOllama(project, homes, candidate, previous, signal),
    publish: data => {
      feed.publish(data)
      try {
        store.saveStory(project, data.markdown)
      } catch (error) {
        console.error('PeekPal could not save this story. ' + error.message)
      }
    },
    onError: error => console.error('PeekPal story unavailable. ' + error.message),
  })
  // Activity is an extra. If it fails, say so once and keep the stories going.
  let activityFailed = false
  function activityError(error) {
    if (!activityFailed) console.error('PeekPal activity unavailable. ' + error.message)
    activityFailed = true
  }
  async function publishGit(commitsOnly = false) {
    try {
      const data = await reportGit(commitsOnly)
      if (data && !stopped) feed.publishActivity([{ event: 'git.changed', data }])
    } catch (error) {
      activityError(error)
    }
  }
  function publishActivity(files) {
    try {
      const { events, finished } = activity.scan(files)
      feed.publishActivity(events)
      if (finished) void publishGit()
    } catch (error) {
      activityError(error)
    }
  }
  publishActivity(seen)
  const pending = file + '.' + randomBytes(8).toString('hex')
  try {
    feed.server.listen(port, host)
    await once(feed.server, 'listening')
    writeFileSync(pending, key, { mode: 0o600, flag: 'wx' })
    renameSync(pending, file)
  } catch (error) {
    feed.close()
    try { unlinkSync(pending) } catch {}
    throw error
  }
  history.refresh()
  // A linked worktree can commit without a local turn or session wakeup.
  async function pollCommits() {
    await publishGit(true)
    if (!stopped) gitTimer = setTimeout(pollCommits, 2000)
  }
  let gitTimer = setTimeout(pollCommits, 2000)
  let stopWakeups
  function stop() {
    if (stopped) return
    stopped = true
    clearTimeout(gitTimer)
    stopWakeups?.()
    updates.stop()
    history.stop()
    try {
      if (readKey() === key) unlinkSync(file)
    } catch {
      console.error('Check the temporary credential. Cleanup failed.')
      process.exitCode = 1
    }
    feed.close()
    for (const signal of signals) process.off(signal, stop)
  }
  const signals = ['SIGINT', 'SIGTERM', 'SIGHUP']
  for (const signal of signals) process.on(signal, stop)
  stopWakeups = startSessionWakeups(homes, async () => {
    const next = await sessionFiles(homes)
    if (stopped) return
    publishActivity(next)
    const changed = []
    for (const [path, current] of next) {
      const previous = seen.get(path)
      const sameFile = previous?.identity === current.identity
      if (sameFile && previous.size === current.size) continue
      changed.push({ path, offset: sameFile && previous.size < current.size ? previous.size : 0 })
    }
    seen = next
    if (changed.length) updates.observe({ sourceRevision: ++sourceRevision, files: [...next.keys()], changed })
  }, error => {
    console.error('Cannot scan chat files. ' + error.message)
    process.exitCode = 1
    stop()
  })
  console.error('PeekPal listening on http://' + host + ':' + port + '/stories · run peekpal watch in the same directory')
}

const [action, mode, ...rest] = process.argv.slice(2)
process.stdout.on('error', error => process.exit(error.code === 'EPIPE' ? 0 : 1))
if (action === 'serve' && [undefined, '--stories'].includes(mode) && !rest.length) {
  try {
    await serve()
  } catch (error) {
    console.error(error.code === 'EADDRINUSE' ? 'Port ' + port + ' is in use. Choose another PEEKPAL_PORT.' :
      'Cannot start PeekPal. ' + error.message)
    process.exitCode = 1
  }
} else if (action === 'watch' && [undefined, '--json', '--sse', '--stories'].includes(mode) && !rest.length) {
  try {
    await watch(readKey(), mode)
  } catch {
    console.error('Feed unavailable. Check serve in this directory, then reconnect with watch.')
    process.exitCode = 1
  }
} else if (action === 'export' && !mode) {
  try {
    await saveUsage()
  } catch (error) {
    console.error('Cannot save usage. ' + error.message)
    process.exitCode = 1
  }
} else if (action === 'report' && !mode) {
  try {
    await reportUsage()
  } catch (error) {
    console.error(error.code === 'ENOENT' ? 'Nothing saved yet. Run peekpal export first.' : 'Cannot read usage. ' + error.message)
    process.exitCode = 1
  }
} else if (action === 'prompt' && !mode && !rest.length) {
  const { storyInstructions } = await import('../src/story-prompt.js')
  process.stdout.write(storyInstructions() + '\n')
} else {
  console.error('Usage: peekpal serve | peekpal watch [--sse | --json | --stories] | peekpal export | peekpal report | peekpal prompt')
  if (action && action !== '--help') process.exitCode = 1
}
