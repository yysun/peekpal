// The skill and the server are separate, but should price and tell the same work alike.
// A failure means one of them changed. Update the other, or drop the check if they are meant to differ.
import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { source } from './skill.js'

const server = join(import.meta.dirname, '../server')
for (const [name, theirs] of [['rates.json', 'src/rates.json'], ['local-update.md', 'prompts/local-update.md']])
  test(name + ' is the same in the skill and the server', () =>
    assert.equal(readFileSync(join(source, 'common', name), 'utf8'), readFileSync(join(server, theirs), 'utf8')))
