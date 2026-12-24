import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { mkdirSync, mkdtempSync, realpathSync, rmSync, symlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'
import { storyChatEvidence } from '../src/story-prompt.js'
import { readProjectOverview } from '../src/project-evidence.js'

test('story evidence covers scoped Git changes, current docs, and earlier decisions', async t => {
  const root = realpathSync(mkdtempSync(join(tmpdir(), 'peekpal-story-')))
  t.after(() => rmSync(root, { recursive: true, force: true }))
  const project = join(root, 'peekpal')
  const git = (...args) => execFileSync('git', args, { cwd: root, stdio: 'pipe' })
  function write(path, text) {
    const file = join(root, path)
    mkdirSync(dirname(file), { recursive: true })
    writeFileSync(file, text)
  }
  git('init', '-q')
  write('peekpal/.gitignore', '.docs/ignored.md\n')
  write('peekpal/README.md', 'PeekPal project overview\n')
  write('peekpal/.docs/reqs/monitor.md', 'The monitor should show current workstreams.\n')
  write('peekpal/package.json', '{}\n')
  write('peekpal/src/reader.js', "export const state = 'committed'\n")
  write('outside.md', 'Evidence for a different project.\n')
  git('add', '.')
  git('-c', 'user.name=PeekPal Test', '-c', 'user.email=peekpal@example.invalid',
    '-c', 'core.hooksPath=/dev/null', '-c', 'commit.gpgsign=false', 'commit', '-qm', 'Commit the baseline')
  write('peekpal/src/reader.js', "export const state = 'staged'\n")
  git('add', 'peekpal/src/reader.js')
  write('peekpal/src/reader.js', "export const state = 'unstaged'\n")
  write('peekpal/package.json', '{"scripts":{"serve":"node bin/peekpal.js serve"}}\n')
  write('peekpal/src/new-view.js', 'export const view = "conversation"\n')
  write('peekpal/.docs/done/current.md', 'Terminal transcript verified in a local replay.\n')
  write('peekpal/.docs/ignored.md', 'Ignored draft evidence.\n')
  symlinkSync(join(root, 'outside.md'), join(project, '.docs/external.md'))
  write('outside.md', 'New evidence for a different project.\n')

  const entries = [
    { kind: 'user', text: 'Original request to fix the monitor.' },
    { kind: 'answer', text: 'Earlier decision to keep the known caveat.' },
    ...Array.from({ length: 60 }, (_, index) => ({ kind: 'progress', text: index + ' ' + 'x'.repeat(1600) })),
    { kind: 'answer', text: 'Latest correction preserves the caveat.' },
  ]
  const { sessions: [session] } = storyChatEvidence({ loading: 0, unavailable: 0, sessions: [
    { id: 1, state: 'ended', updatedAt: '2026-12-16T17:00:00Z', entries },
  ] })
  assert.ok(session.messages.length > 12)
  assert.ok(session.omittedMessages > 0)
  assert.deepEqual(session.messages.slice(0, 2), entries.slice(0, 2))
  assert.deepEqual(session.messages.at(-1), entries.at(-1))

  const update = await readProjectOverview(project)
  assert.ok(update.evidence.unstagedChanges.some(entry => entry.path === 'package.json'))
  assert.ok(update.paths.has('package.json'))
  assert.ok(!update.paths.has('outside.md'))
  assert.match(update.evidence.recentCommits, /Commit the baseline/)
  assert.ok(update.evidence.stagedChanges.some(entry => entry.path === 'src/reader.js'))
  for (const path of ['src/new-view.js', '.docs/reqs/monitor.md', '.docs/done/current.md']) assert.ok(update.paths.has(path), path)
  assert.ok(!update.paths.has('.docs/ignored.md'))
  assert.equal(update.evidence.projectDocuments.overview.text, 'PeekPal project overview\n')
})
