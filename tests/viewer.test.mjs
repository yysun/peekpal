// Test the distributed folder against isolated Desktop logs and the real scene.
import test, { before, after } from 'node:test'
import assert from 'node:assert/strict'
import { spawn, execFileSync } from 'node:child_process'
import { mkdirSync, readFileSync, writeFileSync, symlinkSync, unlinkSync, renameSync } from 'node:fs'
import { join, dirname, basename } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { configureHome, installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

// Use the same self-contained scenes as the launcher, without an editor import.
// Each case still has its own workspace, settings and agent logs.
const shared = storyHome({ after })
const app = join(shared.home, 'installed peekpal')
before(() => installForTest(app, shared.env))

// Interactive Codex CLI 0.178.0 with and without its local app server.
const tui = { originator: 'codex-tui', source: 'vscode' }
const standalone = { ...tui, source: 'cli' }
for (const custom of [true, false]) test('project sessions with ' + (custom ? 'CODEX_HOME' : 'default home'), {timeout:60000}, async t => {
  let viewer, closed
  t.after(async () => { viewer?.kill(); await closed })
  const { home, project, env, chat, event, user, agent } = storyHome(t)
  if (!custom) delete env.CODEX_HOME
  configureHome(app, env)
  const target = join(project,'my web')
  mkdirSync(target)
  const alias = join(home,'alias')
  if (process.platform !== 'win32') symlinkSync(target, alias)
  const origin = custom ? tui : standalone
  const prompt = event('item_completed', { item: { type: 'UserMessage', id: 'input', content: [{ type: 'text', text: 'private request' }] } })
  const first = chat(custom ? user('private request') : prompt, process.platform === 'win32' ? target.toUpperCase() : alias,
    'account', custom ? {} : origin)
  chat(user('other'), join(home,'my web'))
  chat(user('nested'), join(target,'nested'))
  for (const fields of [
    {thread_source:'subagent'}, {source:{subagent:'review'}}, {creator_account_id:null}, {originator:'ChatGPT'},
    { source: 'cli' }, { ...origin, source: 'exec' }, { ...origin, originator: 'unknown' },
    { ...origin, thread_source: 'automation' }, { ...origin, parent_thread_id: 'parent' },
    { ...origin, creator_user_id: '' }, { ...origin, creator_account_id: null },
  ]) chat(user('excluded'), target, 'different', fields)
  chat(user('outside'), project, 'different', origin)
  viewer = spawn(godot,
    ['--headless','--path',app,'--log-file',join(home,'viewer.log'),'--',...fixtureArgs(env), '--project=' + slashes(target)],{env})
  closed = new Promise(resolve => viewer.on('close',resolve))

  let out = ''
  for (const stream of [viewer.stdout,viewer.stderr]) stream.on('data', data => out += data.toString().replaceAll('\r', ''))
  async function until(re) {
    const limit = Date.now()+12000
    while (!re.test(out)) {
      assert.ok(viewer.exitCode === null && Date.now()<limit, re+'\n'+out)
      await wait(50)
    }
  }
  await until(/^active 1$/m)
  assert.match(out,/^watching 1$/m)
  const say = text => event('item_completed',{item:{id:'shared', type:'AgentMessage',phase:'commentary',content:[{type:'Text',text}]}})
  const command = (id,code) => event('item_completed',{item:{id,type:'CommandExecution',exit_code:code,aggregated_output:'private result'}})
  first.append(event('item_completed',{item:{id:'mcp',type:'McpToolCall',output:'Confidential content'}}) + say('Confidential content'))
  first.append(say('private request')+command('bad',1)+say('private result'))
  await until(/^tool.finished failed$/m)
  assert.doesNotMatch(out,/floating headline/)
  first.append(say('Checking the flight path.'))
  await until(/floating headline/)
  const second = chat(user('other task')+say('Working on the wings.'),target,'account',custom ? origin : {})
  const newDir = join(dirname(second.file),'new')
  mkdirSync(newDir)
  const newFile = join(newDir,basename(second.file))
  renameSync(second.file,newFile)
  await until(/^active 2$/m)
  first.append(command('retry',0)+event('task_complete'))
  await until(/active 2[\s\S]*tool.finished\nturn.finished\nactive 1/)
  chat(user('fast')+command('fast',0)+event('task_complete'),target)
  await until(/watching 3[\s\S]*tool.finished\nturn.finished\nactive 1/)
  assert.equal(out.match(/^tool.finished/gm)?.length,4) // Three commands and one MCP call
  for (let n=0;n<8;n++) chat(user('more'),target)
  await until(/^active 9$/m)
  const mixed = chat(user('different account')+command('private',0),target,'other-account',custom ? standalone : {})
  await until(/^mixed 0$/m)
  assert.match(out,/headline cleared/)
  assert.equal(out.match(/^tool.finished/gm)?.length,4) // Three commands and one MCP call
  unlinkSync(mixed.file)
  await until(/mixed 0[\s\S]*watching 11[\s\S]*active 9/)
  assert.doesNotMatch(out,/SCRIPT ERROR|ERROR:|private request|private result|Working on the wings/)
})

test('packaged replay controls filter time and workspace', {timeout:75000}, async t => {
  const {home, project, env, chat, event, agent} = storyHome(t)
  configureHome(app, env)
  const context = JSON.stringify({type:'turn_context',payload:{model:'gpt-6.3-astra'}})+'\n'
  const usage = event('token_count',{turn_id:undefined,info:{
    total_token_usage:{total_tokens:15000},
    last_token_usage:{input_tokens:10000,cached_input_tokens:5000,output_tokens:5000,reasoning_output_tokens:200}
  }})
  const reply = context + usage + usage
  for (const minutes of [5, 90, 1600, 11000]) {
    const file = chat(agent('A safe update')+reply+event('task_complete'), project, 'account', minutes === 5 ? tui : {}).file
    const timestamp = new Date(Date.now()-minutes*60000).toISOString()
    writeFileSync(file,readFileSync(file,'utf8').replace(/"timestamp":"[^"]+"/g, '"timestamp":"'+timestamp+'"'))
  }
  chat(agent('Elsewhere')+event('task_complete'),join(project,'nested'))
  // The process deadline covers two tours of all four views and five replay scans.
  const viewer = spawn(godot,
    ['--headless','--path',app,'--log-file',join(home,'replay.log'),'--script',join(import.meta.dirname,'replay_test.gd'),'--',...fixtureArgs(env), '--project=' + slashes(project)],
    {env,timeout:60000,killSignal:'SIGKILL'})
  let output = ''
  viewer.stdout.on('data', bytes => {
    output += bytes
    if (String(bytes).includes('add simultaneous sessions')) {
      chat(agent('First visible note')+reply)
      chat(agent('Another visible note')+reply)
    }
    if (String(bytes).includes('paused for replacement')) {
      renameSync(join(home,'.codex','sessions'),join(home,'old'))
      mkdirSync(join(home,'.codex','sessions'))
    }
  })
  viewer.stderr.on('data', bytes => { output += bytes })
  assert.equal(await new Promise(resolve => viewer.once('close',resolve)), 0, output)
  assert.doesNotMatch(output,/SCRIPT ERROR|ERROR:/)
  assert.match(output,/replay controls passed/)
})

// Thirteen observation intervals plus Git and Windows inventory processes on the runner.
const worktreeTimeout = process.platform === 'win32' ? 150000 : 75000
test('Plane tracks commits in linked worktrees while chats outside the watched subfolder stay out', {timeout:worktreeTimeout + 15000}, async t => {
  const {home, project, env, chat, agent} = storyHome(t)
  const watched = join(project,'watched')
  mkdirSync(watched)
  chat(agent('Checking the flight path.'),watched)
  configureHome(app, env)
  const git = (cwd, ...args) => execFileSync(process.platform === 'win32' ? 'git' : '/usr/bin/git', ['-c','user.name=Fixture','-c','user.email=fixture@example.org', ...args], {cwd,env,stdio:'pipe'})
  const commit = (cwd, name, ...args) => {
    writeFileSync(join(cwd,'file'),name+'\n')
    git(cwd,'add','file')
    git(cwd,'commit','-m',name,...args)
  }
  git(project,'init','-b','main')
  const other = join(home,'linked worktree')
  const viewer = spawn(godot,['--headless','--path',app,'--script',join(import.meta.dirname,'balloon_test.gd'),'--',...fixtureArgs(env), '--project=' + slashes(watched)],{env,timeout:worktreeTimeout})
  t.after(() => viewer.kill())
  let output = ''
  viewer.stdout.on('data', bytes => {
    output += bytes
    if (String(bytes).includes('step start')) {
      commit(watched,'first')
      writeFileSync(join(watched,'file'), 'pending edit\n')
      writeFileSync(join(project,'new file'), 'untracked sibling')
    }
    if (String(bytes).includes('step advance')) {
      unlinkSync(join(project,'new file'))
      commit(watched,'second')
    }
    if (String(bytes).includes('step amend')) commit(watched,'edited','--amend')
    if (String(bytes).includes('step other')) {
      git(project,'worktree','add','-b','feature',other)
      chat(agent('Other worktree activity.'),other,'other-account')
      const unrelated = join(home,'separate')
      mkdirSync(unrelated)
      git(unrelated,'init')
      commit(unrelated,'unrelated')
    }
    if (String(bytes).includes('step linked ')) commit(other,'elsewhere')
    if (String(bytes).includes('step sync ')) git(project,'merge','--ff-only','feature')
    if (String(bytes).includes('step detach ')) git(other,'switch','--detach')
    if (String(bytes).includes('step detached ')) commit(other,'unattached')
    if (String(bytes).includes('step switch ')) git(project,'switch','feature')
    if (String(bytes).includes('step sibling')) commit(project,'sibling only')
    if (String(bytes).includes('step rewrite')) commit(watched,'amended sibling','--amend')
    if (String(bytes).includes('step replay')) commit(watched,'live')
  })
  viewer.stderr.on('data', bytes => { output += bytes })
  assert.equal(await new Promise(resolve => viewer.once('close',resolve)),0,output)
  assert.doesNotMatch(output,/SCRIPT ERROR|ERROR:/)
  assert.deepEqual([...output.matchAll(/^step \w+ (\d+)/gm)].map(m=>Number(m[1])),[0,1,2,2,2,3,3,3,4,4,5,5,6],output)
  assert.match(output,/final balloons 6/)
})

// Windows CI can spend more than 12 seconds on the first three-worktree scan.
// Allow for the inventory and Git subprocesses across all 15 steps.
const reminderTimeout = process.platform === 'win32' ? 300000 : 50000
const reminderStepTimeout = process.platform === 'win32' ? 45000 : 12000
test('turn-end headlines check each worktree once per live completion', {timeout:reminderTimeout + 10000}, async t => {
  const {home, project, env, chat, event, claudeChat, claudeUser, claudeSays} = storyHome(t)
  configureHome(app, env)
  const git = (cwd, ...args) => execFileSync(process.platform === 'win32' ? 'git' : '/usr/bin/git',
    ['-c','user.name=Fixture','-c','user.email=test@example.org', ...args], {cwd,env,stdio:'pipe'})
  git(project,'init','-b','main')
  writeFileSync(join(project,'file'),'clean')
  git(project,'add','file')
  git(project,'commit','-m','first')
  const a = join(home,'feature-alpha-worktree'), b = join(home,'feature-beta-worktree')
  for (const dir of [a,b]) git(project,'worktree','add','--detach',dir)
  writeFileSync(join(a,'file'),'staged')
  git(a,'add','file')
  writeFileSync(join(a,'file'),'clean')
  writeFileSync(join(b,'new'),'new')
  const old = chat(event('task_complete'),a)
  const peer = claudeChat(claudeUser('also here',{cwd:a}),a.replace(/[^a-zA-Z0-9]/g,'-'))
  const other = claudeChat(claudeUser('start',{cwd:b}),b.replace(/[^a-zA-Z0-9]/g,'-'))
  const clean = chat(event('user_message',{message:'clean'}))
  const finish = event('task_started')+event('task_complete')
  const steps = {
    live() { old.append(finish); other.append(claudeSays('done')); clean.append(event('task_complete')) },
    again() { writeFileSync(join(a,'second'),'extra'); old.append(finish + finish) },
    failed() { old.append(finish) },
    early() { peer.append(claudeSays('done')) },
    due() { old.append(finish + finish) },
    newer() { writeFileSync(join(a,'third'),'extra'); old.append(finish) },
    renew() { other.append(claudeUser('renew',{cwd:b})+claudeSays('done')) },
    partial() {
      git(a,'commit','-m','staged only')
      git(a,'branch','private-topic')
      git(a,'branch','merged','main')
      git(a,'update-ref','refs/remotes/origin/other','HEAD')
      unlinkSync(join(a,'third'))
      old.append(finish)
      other.append(claudeUser('still dirty',{cwd:b})+claudeSays('done'))
    },
    photo() { git(project,'branch','-m','trunk'); unlinkSync(join(b,'new')); other.append(claudeUser('clean',{cwd:b})+claudeSays('done')) },
    removed() { git(project,'worktree','remove','--force',a) },
    restart() {
      writeFileSync(join(b,'new'),'new')
      other.append(claudeUser('again',{cwd:b})+claudeSays('done'))
      // A staged gitlink belongs to the parent checkout even without a populated child.
      git(project,'update-index','--add','--cacheinfo','160000',git(project,'rev-parse','HEAD').toString().trim(),'module')
      clean.append(finish)
    },
    conflict() { chat(event('task_complete'),project,'another-account') },
    clear() { unlinkSync(join(b,'new')); other.append(claudeUser('check',{cwd:b})+claudeSays('done')) },
    pending() { writeFileSync(join(b,'new'),'new'); other.append(claudeUser('pending',{cwd:b})+claudeSays('done')) },
    cancel() { unlinkSync(join(b,'new')); other.append(claudeUser('cancel',{cwd:b})+claudeSays('done')) },
  }
  const viewer = spawn(godot,['--headless','--path',app,'--script',join(import.meta.dirname,'reminder_test.gd'),'--',
    ...fixtureArgs(env),'--project='+slashes(project)],{env,timeout:reminderTimeout})
  const closed = new Promise(resolve => viewer.once('close',resolve))
  t.after(async () => { viewer.kill(); await closed })
  let output = ''
  viewer.stdout.on('data', bytes => { output += bytes })
  viewer.stderr.on('data', bytes => { output += bytes })
  for (const [name,run] of Object.entries(steps)) {
    const limit = Date.now()+reminderStepTimeout
    while (!output.includes('fixture '+name)) {
      assert.ok(viewer.exitCode === null && !viewer.signalCode, name+' exit '+(viewer.signalCode ?? viewer.exitCode)+'\n'+output)
      assert.ok(Date.now()<limit, 'Timed out after '+reminderStepTimeout+' ms waiting for fixture '+name+'\n'+output)
      await wait(30)
    }
    run()
    writeFileSync(join(home,name+'.ready'),'')
  }
  assert.equal(await closed,0,output)
  assert.doesNotMatch(output,/SCRIPT ERROR|ERROR:/)
  assert.match(output,/reminder passed/)
})
