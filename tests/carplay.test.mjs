// Verify the Mac side of the manual CarPlay trial on a disposable viewer.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { join } from 'node:path'
import test from 'node:test'

test('CarPlay trial shares both sample headlines in order', { skip: process.platform !== 'darwin' }, () => {
  const output = execFileSync(process.execPath, [join(import.meta.dirname, 'carplay.mjs'), '--headless'],
    { encoding: 'utf8', timeout: 125000 })
  assert.deepEqual(output.trim().split('\n'), ['Mac snapshot Working', 'Mac snapshot Passed'])
})
