// The native test launches a real Windows viewer with disposable homes only.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { copyFileSync, cpSync, linkSync, mkdirSync, readFileSync, readdirSync, renameSync, rmSync, symlinkSync, unlinkSync } from 'node:fs'
import { basename, join, resolve } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './app.js'
import { storyHome } from './story-home.js'

test('Windows paths and scanner output in Godot', { skip: process.platform === 'win32' && !process.env.GODOT }, t => {
  const { home, env } = storyHome(t)
  const app = join(home, 'app')
  install(app)
  const out = execFileSync(godot, ['--headless','--path',app,'--script',join(import.meta.dirname,'windows_test.gd')],
    { env, encoding:'utf8', timeout:10000 })
  assert.match(out, /windows protocol passed/)
})

test('Windows app deployment, waiting, live activity, switching and mixed accounts',
  { skip: process.platform !== 'win32', timeout:480000 }, async t => {
    const cleanup = []
    const { home, root, chat, user, event, claudeChat, claudeUser, claudeHome } = storyHome({after: fn => cleanup.push(fn)})
    const project = join(home,'my project')
    mkdirSync(project)
    let app = join(home,'installed app')
    install(app)
    for (const name of ['godotpal', 'smol-toml'])
      cpSync(join(import.meta.dirname, '../node_modules', name), join(home, 'node_modules', name), { recursive: true })
    // Seed the old cache so this test also exercises offline adoption.
    mkdirSync(join(home, 'PeekPal'))
    copyFileSync(godot, join(home, 'PeekPal', basename(godot)))
    // Godot queries Windows known folders during import under the disposable USERPROFILE.
    for (const folder of ['Desktop', 'Documents', 'Downloads', 'Music', 'Pictures', 'Videos'])
      mkdirSync(join(home, folder), { recursive: true })
    const env = { ...process.env, LOCALAPPDATA:home, CODEX_HOME:root, CLAUDE_CONFIG_DIR:claudeHome, USERPROFILE:home }
    const launch = (...args) => execFileSync(process.execPath,[join(app,'scripts/live.mjs'),...args],
      { cwd:project, env, encoding:'utf8', timeout:400000 })
    const cache = join(home,'PeekPal')
    const dir = () => join(cache,readdirSync(cache).find(name => /^[A-F0-9]{32}$/.test(name)))
    const pid = () => Number(/^viewer (\d+)/m.exec(log())[1])
    const log = () => readFileSync(join(dir(),'viewer.log'),'utf8')
    t.after(async () => {
      try { process.kill(pid()) } catch {}
      await wait(800)
      cleanup.forEach(fn => fn())
    })
    assert.match(launch(),/0 eligible sessions · plane/)
    assert.equal(readdirSync(join(cache, 'apps')).length, 1)
    assert.ok(!readdirSync(home).includes('GodotPal'))
    assert.ok(readdirSync(join(home, 'Pal/runtimes/godot/4.8-stable')).length)
    const first = pid()
    // A viewer attached to the console that started it would keep that window open.
    const report = join(home, 'console.txt')
    execFileSync(join(process.env.SystemRoot, 'System32/WindowsPowerShell/v1.0/powershell.exe'), ['-NoProfile', '-NonInteractive', '-Command', `
      $ErrorActionPreference = 'Stop'
      $kernel = Add-Type -PassThru -Name Kernel -Namespace Test -MemberDefinition '[DllImport("kernel32.dll")] public static extern bool FreeConsole(); [DllImport("kernel32.dll")] public static extern bool AttachConsole(uint id);'
      $null = $kernel::FreeConsole()
      [IO.File]::WriteAllText($env:TEST_REPORT, $kernel::AttachConsole(${first}))
    `], { windowsHide: true, timeout: 30000, env: { ...process.env, TEST_REPORT: report } })
    assert.equal(readFileSync(report, 'utf8'), 'False')
    // The running viewer must load later views even after npm removes this installation.
    rmSync(app, { recursive: true, maxRetries: 5 })
    app = join(home, 'second install')
    install(app)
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
      assert.match(launch(name),new RegExp('1 eligible sessions · ' + name))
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
