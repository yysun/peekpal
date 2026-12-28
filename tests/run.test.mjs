// The table in run.mjs must keep up with the code.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { existsSync } from 'node:fs'
import { join } from 'node:path'
import { choose, rules } from './run.mjs'

const root = join(import.meta.dirname, '..')
const chosen = (...files) => new Set([...choose(files).values()].flatMap(set => [...set]))

test('every row names tests that exist and files that exist', () => {
  const files = execFileSync('git', ['ls-files', '--cached', '--others', '--exclude-standard'], { cwd: root, encoding: 'utf8' }).split('\n')
  for (const [kind, match, tests] of rules) {
    assert.ok(files.some(file => match.test(file)), kind + ' matches no file')
    for (const name of tests) assert.ok(existsSync(join(root, name)), kind + ' names ' + name)
  }
})

test('a change runs what it needs, and an unknown file runs every app test', () => {
  assert.equal(chosen('README.md', 'docs/guide.md', '.docs/README.md').size, 0)
  assert.ok(chosen('app/common/claude_log.gd').has('tests/reader.test.mjs'))
  assert.ok(!chosen('app/common/claude_log.gd').has('tests/phone-voice.test.mjs'))
  assert.ok([...chosen('web/viewer/src/sky.js')].every(name => name.startsWith('web/')))
  assert.deepEqual([...chosen('tests/city_test.gd')], ['tests/plane.test.mjs'])
  assert.ok(chosen('tests/fixtures/stories.json').has('tests/story.test.mjs'))
  for (const file of ['app/common/host.gd', 'app/common/brand_new.gd', 'app/project.godot'])
    for (const name of ['reader', 'plane', 'speech', 'choice']) assert.ok(chosen(file).has(`tests/${name}.test.mjs`), file)
})
