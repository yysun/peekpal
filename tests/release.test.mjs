// The release command must reject partial or stale Actions results before touching a tag.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import { verifyChecks } from '../tools/release.mjs'

const passed = () => ({
  headSha: 'candidate',
  conclusion: 'success',
  jobs: ['macOS', 'Windows'].map(platform => ({
    name: 'npm test (' + platform + ')',
    conclusion: 'success',
    steps: [{ name: 'Test full release', conclusion: 'success' }]
  }))
})

test('both platforms must pass the full suite on the same release commit', () => {
  verifyChecks(passed(), 'candidate')
  assert.throws(() => verifyChecks(passed(), 'other'), /different commit/)
  for (const index of [0, 1]) {
    for (const change of [
      run => run.jobs.splice(index, 1),
      run => { run.jobs[index].conclusion = 'failure' },
      run => { run.jobs[index].steps[0].conclusion = 'skipped' },
      run => { run.jobs[index].steps[0].name = 'Test changes in this push' }
    ]) {
      const run = passed()
      change(run)
      assert.throws(() => verifyChecks(run, 'candidate'), /macOS|Windows/)
    }
  }
})

test('the release workflow runs app, end-to-end, browser and relay tests together', () => {
  const workflow = readFileSync(new URL('../.github/workflows/release-checks.yml', import.meta.url), 'utf8')
  assert.match(workflow, /name: Test full release\s+if: env.FULL == 'true'\s+shell: bash\s+run: npm run test:all/)
  const list = execFileSync(process.execPath, ['tests/run.mjs', '--all', '--list'], { encoding: 'utf8' })
  assert.match(list, /Running (\d+) of \1 test files/)
  for (const file of ['tests/e2e.mjs', 'tests/headline-parity', 'web/viewer/tests/pages', 'web/relay/tests/phone'])
    assert.equal(list.split(file).length, 2, file + ' should run once')
})
