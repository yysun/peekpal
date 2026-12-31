// Exercise cache retirement with disposable builds, including interleaved launchers.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import fs, { existsSync, mkdirSync, mkdtempSync, readdirSync, renameSync, rmdirSync, rmSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs'
import { syncBuiltinESMExports } from 'node:module'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import test from 'node:test'
import { cleanViewerCopies, viewerCopy } from '../app/scripts/viewer-copy.mjs'

const pins = path => join(path, '.peekpal-viewers')
const age = (path, days) => {
  const then = new Date(Date.now() - days * 86400000)
  utimesSync(path, then, then)
}

function fixture(t) {
  const home = mkdtempSync(join(tmpdir(), 'peekpal-retention-'))
  t.after(() => rmSync(home, { recursive: true, force: true, maxRetries: 5 }))
  const root = join(home, 'apps'), source = join(home, 'source')
  mkdirSync(join(source, 'kart/kit'), { recursive: true })
  for (const name of ['project.godot', 'kart/kit/race.scn', 'kart/kit/race-future.scn'])
    writeFileSync(join(source, name), 'fixture')
  function launch(version) {
    writeFileSync(join(source, 'main.tscn'), version)
    return viewerCopy(source, root)
  }
  function unused(version, days) {
    const { path, token } = launch(version)
    rmSync(join(pins(path), token))
    age(path, days)
    return path
  }
  const current = unused('current', 30)
  return { home, root, current, launch, unused }
}

test('keep current, previous and seven days of builds, ignoring unmanaged data and links', t => {
  const { home, root, current, unused } = fixture(t)
  const expired = unused('expired', 10), previous = unused('previous', 8)
  const legacy = join(root, 'a'.repeat(64))
  mkdirSync(legacy)
  writeFileSync(join(legacy, 'project.godot'), 'legacy')
  age(legacy, 28)
  const unrelated = join(root, 'retired-' + 'd'.repeat(64), 'copy')
  mkdirSync(unrelated, { recursive: true })
  const outside = join(home, 'dev')
  mkdirSync(pins(outside), { recursive: true })
  writeFileSync(join(outside, 'project.godot'), 'outside')
  age(outside, 30)
  symlinkSync(outside, join(root, 'b'.repeat(64)), 'junction')
  cleanViewerCopies(current)
  assert.ok(!existsSync(expired))
  for (const path of [current, previous, legacy, unrelated, outside, pins(outside)]) assert.ok(existsSync(path))
  const recent = unused('recent', 6)
  unused('newest', 1)
  cleanViewerCopies(current)
  assert.ok(existsSync(recent))
  assert.ok(!existsSync(previous))
})

test('all reservations matter, including pending, ambiguous, live and exited processes', t => {
  const { current, unused, launch } = fixture(t)
  unused('previous', 8)
  const first = launch('shared'), second = launch('shared')
  const dir = pins(first.path)
  const exited = Number(execFileSync(process.execPath, ['-p', 'process.pid']))
  renameSync(join(dir, first.token), join(dir, first.token + '.' + exited))
  age(first.path, 9)
  cleanViewerCopies(current)
  assert.deepEqual(readdirSync(dir), [second.token])
  const live = join(dir, second.token + '.' + process.pid)
  renameSync(join(dir, second.token), live)
  cleanViewerCopies(current)
  assert.ok(existsSync(live))
  writeFileSync(join(dir, 'unknown'), '')
  rmSync(live)
  cleanViewerCopies(current)
  assert.ok(existsSync(first.path))
  rmSync(join(dir, 'unknown'))
  cleanViewerCopies(current)
  assert.ok(!existsSync(first.path))
})

test('a stalled cleaner cannot move a replacement viewer when it resumes', t => {
  const { root, current, unused, launch } = fixture(t)
  unused('previous', 8)
  const claimed = unused('old', 10)
  rmdirSync(pins(claimed))
  const next = launch('old')
  assert.notEqual(next.path, claimed)
  cleanViewerCopies(current)
  assert.ok(existsSync(claimed))
  const retired = join(root, 'retired-' + 'c'.repeat(64))
  mkdirSync(retired)
  renameSync(claimed, join(retired, 'copy'))
  writeFileSync(join(retired, '.peekpal-retired'), '')
  cleanViewerCopies(current)
  assert.ok(!existsSync(retired))
  assert.ok(existsSync(join(pins(next.path), next.token)))
  assert.ok(existsSync(join(next.path, 'main.tscn')))
})

test('a locked retired copy is retried without exposing a partial build', t => {
  const { root, current, unused, launch } = fixture(t)
  unused('previous', 8)
  const old = unused('old', 9)
  const mock = t.mock.method(fs, 'rmSync', path => {
    if (!path.includes('retired-')) throw Error('unexpected removal')
    rmSyncOriginal(join(path, 'main.tscn'))
    throw Object.assign(Error('busy'), { code: 'EBUSY' })
  })
  const rmSyncOriginal = rmSync
  syncBuiltinESMExports()
  try { cleanViewerCopies(current) } finally {
    mock.mock.restore()
    syncBuiltinESMExports()
  }
  assert.ok(!existsSync(old))
  assert.equal(mock.mock.callCount(), 1)
  const replacement = launch('old')
  assert.ok(existsSync(join(replacement.path, 'main.tscn')))
  cleanViewerCopies(replacement.path)
  assert.ok(!readdirSync(root).some(name => name.startsWith('retired-')))
})
