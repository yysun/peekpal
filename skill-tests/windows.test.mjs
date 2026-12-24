// The native test launches a real Windows viewer with disposable homes only.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { linkSync, mkdirSync, readFileSync, readdirSync, renameSync, symlinkSync, unlinkSync } from 'node:fs'
import { basename, join, resolve } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './skill.js'
import { storyHome } from './story-home.js'

test('Windows paths and scanner output in Godot', { skip: process.platform === 'win32' && !process.env.GODOT }, t => {
  const { home, env } = storyHome(t)
  const app = join(home, 'skill')
  install(app)
  const out = execFileSync(godot, ['--headless','--path',app,'--script',join(import.meta.dirname,'windows_test.gd')],
    { env, encoding:'utf8', timeout:10000 })
  assert.match(out, /windows protocol passed/)
})

test('Windows skill deployment, waiting, live activity, switching and mixed accounts',
  { skip: process.platform !== 'win32', timeout:480000 }, async t => {
    const cleanup = []
    const { home, root, chat, user, event, claudeChat, claudeUser, claudeHome } = storyHome({after: fn => cleanup.push(fn)})
    const project = join(home,'my project')
    mkdirSync(project)
    const app = join(home,'installed skill')
    install(app)
    const env = { ...process.env, LOCALAPPDATA:home, CODEX_HOME:root, CLAUDE_CONFIG_DIR:claudeHome, PEEKPAL_HOME:join(home,'history') }
    const launch = (...args) => execFileSync('powershell.exe',['-NoProfile','-File',join(app,'live.ps1'),...args],
      { cwd:project, env, encoding:'utf8', timeout:400000 })
    const cache = join(home,'PeekPal')
    const dir = () => join(cache,readdirSync(cache).find(name => /^[A-F0-9]{32}$/.test(name)))
    const pid = () => Number(readFileSync(join(dir(),'process.txt'),'utf8').split(/\r?\n/)[0])
    const log = () => readFileSync(join(dir(),'viewer.log'),'utf8')
    t.after(async () => {
      try { process.kill(pid()) } catch {}
      await wait(800)
      cleanup.forEach(fn => fn())
    })
    assert.match(launch(),/0 eligible sessions - plane/)
    const first = pid()
    const until = async pattern => {
      for (let i=0; i<100; i++) {
        if (pattern.test(log())) return
        await wait(200)
      }
      assert.fail(log())
    }
    chat(user('wrong workspace'),home,'other')
    const elsewhere = join(home,'outside')
    mkdirSync(elsewhere)
    const foreign = chat(user('through junction'),project,'other')
    renameSync(foreign.file,join(elsewhere,basename(foreign.file)))
    symlinkSync(elsewhere,join(root,'sessions','junction'),'junction')
    const linked = chat(user('linked'),project,'other')
    linkSync(linked.file,join(home,'linked'))
    const live = chat(user('private request'),project)
    await until(/^watching 1$/m)
    for (const name of ['voyage','kart','live-type','plane']) {
      assert.ok(launch(name).includes('1 eligible sessions - ' + name))
      assert.equal(pid(),first)
    }
    live.append(event('task_complete'))
    await until(/^turn.finished$/m)
    const conflict = chat(user('conflict'),project,'another')
    await until(/^mixed 0$/m)
    claudeChat(claudeUser('private',{cwd:project}),resolve(project).replace(/[^a-zA-Z0-9]/g,'-'))
    await until(/^mixed 1$/m)
    unlinkSync(conflict.file)
    await until(/^watching 2$/m)
    assert.doesNotMatch(log(),/private request|SCRIPT ERROR/)
  })
