import {test} from 'node:test'
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'
import {join} from 'node:path'
import {storyHome} from '../../fixtures/story-home.js'

test('optional local headlines in the packaged viewer', t => {
  const {home, env, project} = storyHome(t)
  const skill = join(home, 'peekpal')
  execFileSync(join(import.meta.dirname,'package.sh'), [skill])
  const godot = process.env.GODOT || '/Applications/Godot.app/Contents/MacOS/Godot'
  const options = {env, timeout:45000, encoding:'utf8'}
  execFileSync(godot,['--headless','--path',skill,'--import'],options)
  const real = process.env.PEEKPAL_TEST_OLLAMA === '1'
  const result = execFileSync(godot,['--headless','--path',skill,'--script',join(import.meta.dirname,'ollama_test.gd'),'--','--project='+project,...real ? ['--real'] : []],options)
  assert.match(result,/controlled narration passed/)
  if (real) assert.match(result,/real narration passed/)
})
