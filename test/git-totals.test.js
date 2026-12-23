import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { appendFileSync, mkdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { createGitReports } from '../src/git-totals.js'
import { storyHome } from '../fixtures/story-home.js'

test('Git reports new commits and changed totals once, and never invents work', async t => {
  const { project } = storyHome(t)
  const git = (...args) => execFileSync('git', ['-c', 'user.name=T', '-c', 'user.email=t@example.com', ...args],
    { cwd: project, stdio: 'pipe' })
  const file = join(project, 'secret-name.txt')
  git('init', '-q')
  writeFileSync(file, 'one\ntwo\n')
  git('add', '.')
  git('commit', '-qm', 'Secret message')
  const report = createGitReports(project)
  assert.equal(await report(), null)

  appendFileSync(file, 'three\n')
  writeFileSync(join(project, 'new.txt'), 'new\n')
  const none = { files: 0, added: 0, deleted: 0 }
  assert.deepEqual(await report(), { commits: 0, committed: none, uncommitted: { files: 1, added: 1, deleted: 0 }, untracked: 1 })
  assert.equal(await report(), null)

  git('add', '.')
  git('commit', '-qm', 'Second')
  // Two turns can end together. The commit is reported once.
  assert.deepEqual(await Promise.all([report(), report()]),
    [{ commits: 1, committed: { files: 2, added: 2, deleted: 0 }, uncommitted: none, untracked: 0 }, null])
  git('commit', '-q', '--amend', '-m', 'Reworded')
  assert.equal(await report(), null)
})

test('thousands of untracked files do not hide other changes', async t => {
  const { project } = storyHome(t)
  const git = (...args) => execFileSync('git', ['-c', 'user.name=T', '-c', 'user.email=t@example.com', ...args],
    { cwd: project, stdio: 'pipe' })
  git('init', '-q')
  writeFileSync(join(project, 'a.txt'), 'a\n')
  git('add', '.')
  git('commit', '-qm', 'First')
  const report = createGitReports(project)
  await report()
  mkdirSync(join(project, 'installed'))
  for (let i = 0; i < 3000; i++) writeFileSync(join(project, 'installed', 'a-rather-long-package-file-name-' + i + '.js'), '')
  appendFileSync(join(project, 'a.txt'), 'b\n')
  const { uncommitted, untracked } = await report()
  assert.deepEqual([uncommitted.added, untracked], [1, 3000])
})

test('the first commit of a new repository becomes the baseline', async t => {
  const { project } = storyHome(t)
  const git = (...args) => execFileSync('git', ['-c', 'user.name=T', '-c', 'user.email=t@example.com', ...args],
    { cwd: project, stdio: 'pipe' })
  git('init', '-q')
  const report = createGitReports(project)
  assert.equal(await report(), null)
  writeFileSync(join(project, 'a.txt'), 'a\n')
  git('add', '.')
  git('commit', '-qm', 'First')
  assert.equal(await report(), null)
  appendFileSync(join(project, 'a.txt'), 'b\n')
  assert.deepEqual((await report()).uncommitted, { files: 1, added: 1, deleted: 0 })
})

test('a folder without Git stays quiet', async t => {
  const { project } = storyHome(t)
  mkdirSync(join(project, 'src'))
  const report = createGitReports(project)
  assert.equal(await report(), null)
})
