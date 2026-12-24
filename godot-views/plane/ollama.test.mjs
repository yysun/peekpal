import {test} from 'node:test'
import assert from 'node:assert/strict'
import {execFileSync, spawnSync} from 'node:child_process'
import {join} from 'node:path'
import {readFileSync, writeFileSync, statSync} from 'node:fs'
import {storyHome} from '../../fixtures/story-home.js'
import {summarizeWithOllama, mergeStory, parseStory} from '../../src/ollama-story.js'

// Reference implementation is used only in this development test. The
// packaged viewer gets synthetic logs and expected results, no JS runtime.
test('Godot matches the server story request and merging', {timeout:155000}, async t => {
  const {home, root, env, project, chat, event, agent, user} = storyHome(t)
  const skill = join(home,'peekpal')
  execFileSync(join(import.meta.dirname,'package.sh'),[skill])
  writeFileSync(join(project,'README.md'),'A second screen for coding projects.\n')
  const ask = 'Keep replay controls aligned when resizing the window.'
  const answer = 'The replay controls and view picker now stay aligned in all four views.'
  const input = JSON.stringify({type:'response_item',timestamp:new Date(Date.now()-2000).toISOString(),payload:{
    type:'message',role:'user',id:'input',content:[{type:'input_text',text:'Private injected text'},{type:'input_text',text:ask}],
    internal_chat_message_metadata_passthrough:{turn_id:'test-turn',content_item_kinds:['user.text','user.text'],
      content_item_metadata:[{provenance:{type:'system'}},{provenance:{type:'user'}}]}}})+'\n'
  const tool = event('item_completed',{item:{id:'tool',type:'CommandExecution',status:'completed',exit_code:0,aggregated_output:'Private tool text'}})
  const progress = agent('Checking the layout.')
  const first = input+user(ask)+tool+progress+progress+agent(answer,'final_answer')
  const {file,append} = chat(first)
  chat(user('Private nested project'),join(project,'nested'))
  const offset = statSync(file).size
  const later = agent('The new model selector lists two local chat models.','final_answer')+event('task_complete')
  const homes = {codexHome:root,claudeHome:env.CLAUDE_CONFIG_DIR}
  const replies = [['Replay stays aligned','Replay',answer],['Two models available','Models','Two local models are available.']].map(([headline,name,changed])=>({
    meaningful:true, headline, context:'A second screen for coding projects.',workstreams:[{quote:changed,name,changed,open:'Complete.'}]}))
  const requests = []
  const original = globalThis.fetch
  let previous = null
  try {
    globalThis.fetch = async (_,opts)=>{
      requests.push(JSON.parse(opts.body))
      return {ok:true,json:async()=>({message:{content:JSON.stringify(replies[requests.length-1])}})}
    }
    for (const start of [0,offset]) {
      if (start) append(later)
      previous = await summarizeWithOllama(project,homes,{files:[file],changed:[{path:file,offset:start}]},previous,new AbortController().signal)
    }
  } finally {globalThis.fetch = original}
  assert.equal(requests.length,2)
  assert.doesNotMatch(JSON.stringify(requests),/Private/)
  const initial = readFileSync(file).subarray(0,offset)
  writeFileSync(file,initial)
  const updates = [['One','Two'],['Three','Four'],['one'],['One','Five']].map(names=>({meaningful:true,headline:'Now '+names.at(-1)+'.',context:'Original context',workstreams:names.map(name=>({name,changed:name+' changed',open:'Check it',quote:'Fixture'}))}))
  const expected = parseStory(updates.reduce((prev,next)=>mergeStory(project,prev,next),null))
  const oracle = join(home,'expected.json')
  writeFileSync(oracle,JSON.stringify({requests,replies,expected,updates,file,later,tool}))
  const godot = process.env.GODOT || '/Applications/Godot.app/Contents/MacOS/Godot'
  const options = {env,timeout:135000,encoding:'utf8'}
  execFileSync(godot,['--headless','--path',skill,'--import'],options)
  const real = process.env.PEEKPAL_TEST_OLLAMA === '1'
  const run = spawnSync(godot,['--headless','--path',skill,'--script',join(import.meta.dirname,'ollama_test.gd'),'--','--project='+project,'--oracle='+oracle,...real ? ['--real'] : []],options)
  const result = run.stdout + run.stderr
  assert.equal(run.status,0,result)
  assert.doesNotMatch(result,/SCRIPT ERROR|ERROR:/)
  assert.match(result,/controlled narration passed/)
  assert.doesNotMatch(result,/Private|Checking the layout/)
  if (real) assert.match(result,/real narration passed/)
})
