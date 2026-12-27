import assert from 'node:assert/strict'
import test from 'node:test'
import { promisify } from 'node:util'
import { execFile } from 'node:child_process'
import { createServer } from 'node:net'
import { join } from 'node:path'
import { cpSync, readFileSync, writeFileSync } from 'node:fs'
import { godot, install } from '../../../tests/app.js'
import { storyHome } from '../../../tests/story-home.js'
import { start } from '../server.mjs'
import { openStore } from '../src/store.mjs'

const run = promisify(execFile)
const root = join(import.meta.dirname, '../../..')

test('Settings to direct iPhone, automatic Node fallback and private Sites handoff', {
  skip: process.platform !== 'darwin', timeout: 75000,
}, async t => {
  const { home, env, project, chat, user, claudeChat, claudeUser } = storyHome(t)
  env.PEEKPAL_HOME = join(home, '.peekpal')
  const app = join(home, 'app')
  const file = join(home, 'node.sqlite')
  const db = openStore(file)
  const relay = await start({ file, host: '127.0.0.1', origin: undefined, port: 0 })
  env.TEST_PUBLISHER = db.publisher()
  env.TEST_HTTP = relay.origin
  t.after(async () => {
    await relay.close()
    db.close()
  })
  install(app)
  for (const file of ['phone.gd','fonts']) cpSync(join(root,'experiments/iphone',file),join(app,file),{recursive:true})
  const port = await new Promise(done => {
    const server = createServer().listen(0,'127.0.0.1',() => {
      const { port } = server.address()
      server.close(() => done(port))
    })
  })
  function substitute(path, before, after) {
    const target = join(app,'common',path)
    const original = readFileSync(target,'utf8')
    const edited = original.replace(before,after)
    assert.notEqual(edited, original)
    writeFileSync(target,edited)
  }
  // The helper has its own separate macOS probe. Keep the integration
  // test inside the disposable HOME, including the simulated secret store.
  substitute('relay_access.gd', '"$helper" "$2"', '/bin/sh "$HOME/helper" "$2"')
  writeFileSync(join(home,'helper'), `while IFS='=' read -r key value; do
  case "$key" in username) name=$value ;; password) secret=$value ;; esac
done
case "$1" in
  store) echo "password=$secret" > "$HOME/$name" ;;
  get) cat "$HOME/$name" ;;
  erase) unlink "$HOME/$name" ;;
esac`)
  substitute('iphone/link.gd','47631',String(port))
  substitute('iphone/mac.gd',/func listen\(\) -> void:[\s\S]*?\n# The phone's owner/, `func listen() -> void:
	if address != "": return
	assert(server.listen(Link.PORT,"127.0.0.1") == OK)
	address = "127.0.0.1"

# The phone's owner`)
  substitute('sites.gd','http.request(endpoint,','http.request(OS.get_environment("TEST_HTTP") + "/api/flight",')
  substitute('iphone/remote.gd','http.request(origin +','http.request(OS.get_environment("TEST_HTTP") +')
  chat(user('test'))
  claudeChat(claudeUser('test'),project.replace(/[^a-zA-Z0-9]/g,'-'))
  const args = ['--headless','--path',app]
  await run(godot,[...args,'--import'],{env,timeout:26000})
  const result = await run(godot,[...args,'--script',join(root,'tests/relay_phone.gd'),'--','--project='+project,'--view=plane'],{env,timeout:40000})
  assert.doesNotMatch(result.stderr,/SCRIPT ERROR|ERROR:/)
  assert.match(result.stdout,/stop and forget passed/)
})
