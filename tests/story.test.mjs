// Exercise live summaries and cold restarts from a packaged viewer, including invalid private caches.
import {test} from 'node:test'
import assert from 'node:assert/strict'
import {spawnSync} from 'node:child_process'
import {join} from 'node:path'
import {existsSync, linkSync, readdirSync, mkdirSync, readFileSync, writeFileSync} from 'node:fs'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { assertPrivate, installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'
import {merged, requests as recorded} from './expected.js'

// The viewer gets synthetic logs. The expected requests and merged story are recorded.
test('stories send the recorded request, merge, and come back after a restart', {timeout:155000}, async t => {
  const {home, env, project, chat, event, agent, user, claudeChat, claudeRow, claudeUser} = storyHome(t)
  const app = join(home,'peekpal')
  installForTest(app, env)
  const options = {env,timeout:135000,encoding:'utf8'}
  writeFileSync(join(project,'README.md'),'Private README marker.\n')
  const ask = 'Keep replay controls aligned when resizing the window.'
  const answer = 'The replay controls and view picker now stay aligned in all four views.'
  const input = JSON.stringify({type:'response_item',timestamp:new Date(Date.now()-2000).toISOString(),payload:{
    type:'message',role:'user',id:'input',content:[{type:'input_text',text:'Private injected text'},{type:'input_text',text:ask}],
    internal_chat_message_metadata_passthrough:{turn_id:'test-turn',content_item_kinds:['user.text','user.text'],
      content_item_metadata:[{provenance:{type:'system'}},{provenance:{type:'user'}}]}}})+'\n'
  const tool = event('item_completed',{item:{id:'tool',type:'CommandExecution',status:'completed',exit_code:0,aggregated_output:'Private tool text'}})
  const progress = agent('Checking the layout.')
  const first = input+user(ask)+tool+progress+progress+agent(answer,'final_answer')
  const {file} = chat(first)
  chat(user('Private nested project'),join(project,'nested'))
  // Claude turns that began elsewhere never enter the request. Those from here have their own test.
  claudeChat(claudeUser('Private Claude prompt',{cwd:home})+claudeRow('assistant',[{type:'tool_use',id:'c',name:'Bash',input:{command:'Private Claude command'}}],{},{id:'m',stop_reason:'tool_use'}),
    project.replace(/[^a-zA-Z0-9]/g,'-'))
  const odd = join(project,'$(touch pwned) `touch pwned`')
  mkdirSync(odd)
  writeFileSync(join(odd,'README.md'),'Odd name.\n')
  chat(user('Private odd project'),odd)
  const later = agent('The new model selector lists two local chat models.','final_answer')+event('task_complete')
  const replies = [['Replay stays aligned','Replay',answer],['Two models available','Models','Two local models are available.']].map(([headline,name,changed])=>({
    meaningful:true, headline,workstreams:[{quote:changed,name,changed,open:'Complete.'}]}))
  const initial = readFileSync(file,'utf8')
  const requests = recorded('codex',[initial,initial+later])
  assert.doesNotMatch(JSON.stringify(requests),/Private/)
  const updates = [['One','Two'],['Three','Four'],['one'],['One','Five']].map(names=>({meaningful:true,headline:'Now '+names.at(-1)+'.',workstreams:names.map(name=>({name,changed:name+' changed',open:'Check it',quote:'Fixture'}))}))
  const store = slashes(join(home,'saved'))
  mkdirSync(store)
  if (process.platform === 'win32') {
    const shared = join(store, 'shared.json')
    writeFileSync(shared, JSON.stringify({ version: 1, headline: 'Shared', workstreams: [] }))
    linkSync(shared, join(store, 'alias.json'))
  }
  const realTurn = event('task_started',{turn_id:'real-turn'}) + user('Fix the login timeout.','real-turn') +
    agent('The login timeout is fixed. All twelve login tests passed.','final_answer','real-turn') +
    event('task_complete',{turn_id:'real-turn'})
  const oracle = join(home,'expected.json')
  writeFileSync(oracle,JSON.stringify({requests,replies,expected:merged,updates,file,later,tool,store,realTurn}))
  const real = process.env.PEEKPAL_TEST_OLLAMA === '1'
  const run = spawnSync(godot,['--headless','--path',app,'--script',join(import.meta.dirname,'ollama_test.gd'),'--',...fixtureArgs(env), '--project=' + slashes(project),'--oracle='+oracle,...real ? ['--real'] : []],options)
  const result = run.stdout + run.stderr
  assert.equal(run.status,0,result)
  assert.doesNotMatch(result,/SCRIPT ERROR|ERROR:/)
  assert.match(result,/controlled narration passed/)
  assert.doesNotMatch(result,/Private|Checking the layout/)
  if (real) assert.match(result,/real narration passed/)

  const folder = join(home,'.peekpal','skills')
  const files = readdirSync(folder).filter(name => !/^(model|view|agent)-/.test(name)) // Menu picks and the last agent are saved beside it.
  assert.equal(files.length,1)
  assert.match(files[0],/^[a-f0-9]{64}\.json$/)
  const cache = join(folder,files[0])
  assertPrivate(env, folder)
  assertPrivate(env, cache)
  const body = readFileSync(cache,'utf8')
  assert.doesNotMatch(body,/Private|account|user|Checking the layout|quote|messages/)
  assert.equal(JSON.parse(body).headline,replies[1].headline)
  assert.deepEqual(Object.keys(JSON.parse(body)).sort(), ['headline','version','workstreams'])
  function restart(title,points,workspace=project,probe="") {
    // Every Windows restart also launches native helpers for the workspace and private files.
    const timeout = probe || process.platform === 'win32' ? 30000 : 18000
    const result = spawnSync(godot,['--headless','--path',app,'--script',join(import.meta.dirname,'cache_test.gd'),'--',...fixtureArgs(env), '--project=' + slashes(workspace),'--ollama=on','--probe='+probe,'--expected='+title,'--points='+points],{...options,timeout})
    assert.ifError(result.error)
    assert.equal(result.status,0,result.stdout+result.stderr)
    assert.match(result.stdout,/cache restart passed/)
    assert.doesNotMatch(result.stdout + result.stderr, /SCRIPT ERROR/)
  }
  // An unfinished turn is history too, even if the cache predates it.
  const active = chat(user('Check playback after restart.'))
  const probe = join(home,'probe.json')
  writeFileSync(probe,JSON.stringify({file:active.file,
    burst:agent('Checking the remote.')+agent('Checking the remote.')+agent('The push succeeded.','final_answer')+event('task_complete'),
    followup:user('Check the replay controls too.'),tool:event('item_completed',{item:{id:'probe',type:'CommandExecution',status:'completed',exit_code:0}}),answer:agent('Playback works after restart.','final_answer')}))
  restart(replies[1].headline,2,project,probe)
  restart('',0,join(project,'nested'))
  const changeOwner = (from,to) => {
    for (const name of readdirSync(join(file,'..'))) {
      const path = join(file,'..',name)
      writeFileSync(path,readFileSync(path,'utf8').replaceAll('"creator_account_id":"'+from+'"','"creator_account_id":"'+to+'"'))
    }
  }
  changeOwner('account','second')
  restart('',0)
  changeOwner('second','account')
  restart('Push confirmed',4)
  restart('',0,odd)
  for (const folder of [home,project,odd,app,process.cwd()]) assert.equal(existsSync(join(folder,'pwned')),false,folder)
  writeFileSync(cache, JSON.stringify({version:1,headline:'Checking playback',workstreams:[]}))
  restart('Checking playback',0)
  writeFileSync(cache,'{broken')
  restart('',0)
  assert.equal(readFileSync(cache,'utf8'),'{broken')
})
