// Validate the exact artifact uploaded by the manual Pages workflow.
import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync, readdirSync } from 'node:fs'
import { Script } from 'node:vm'
import { relayOrigin, watchLive } from '../src/pages.js'

test('Watch live accepts only an explicit HTTPS origin', () => {
  assert.equal(relayOrigin(' https://My.Relay.example:9443/ '), 'https://my.relay.example:9443')
  for (const input of [
    '',
    'http://relay.example',
    '//relay.example',
    'javascript:alert(1)',
    'https://a@relay.example',
    'https://a:b@relay.example',
    'https://relay.example/?key=x',
    'https://relay.example#secret',
    'https://relay.example/code',
    'https://relay.example/..',
    'https://relay.example:65536',
    'https://relay.example\\@elsewhere.net',
  ])
    assert.equal(relayOrigin(input), null, input)
})
test('only an inert sample feed and the Watch live handoff ship to Pages', () => {
  const dir = new URL('../../dist/pages/', import.meta.url)
  assert.deepEqual(readdirSync(dir), ['index.html'])
  const html = readFileSync(new URL('index.html', dir), 'utf8')
  assert.match(html, />DEMO</)
  assert.match(html, />Watch live<\/button>/)
  assert.match(html, /default-src 'none'/)
  assert.match(html, /referrer" content="no-referrer"/)
  assert.doesNotMatch(
    html,
    /connect-src|chatgpt\.site|appgprj_|OAI-Sites-Authorization|\/api\/(flight|stream)|data-relay-stream|type="password"/,
  )
  new Script(html.split('<script>')[1].split('</script>')[0])
})

test('Watch live saves only an origin, requires explicit navigation and tolerates blocked storage', (t) => {
  const saved = new Map(), visits = []
  const field = { focus() {} }, forget = {}, open = {}, form = {}, alert = {}
  const dialog = {
    querySelector: (q) => ({input:field, '#forget-relay':forget, form, '[role=alert]':alert})[q],
    showModal() {}, close() { this.onclose() },
  }
  const globals = {
    document: {querySelector: q => q === '#watch' ? open : dialog},
    location: {pathname:'/peekpal/', assign: v => visits.push(v)},
    localStorage: {getItem: k => saved.get(k), setItem: (k,v) => saved.set(k,v), removeItem: k => saved.delete(k)},
  }
  for (const [name, value] of Object.entries(globals)) {
    const before = Object.getOwnPropertyDescriptor(globalThis, name)
    Object.defineProperty(globalThis,name,{configurable:true,value})
    t.after(() => {
      if (before) Object.defineProperty(globalThis, name, before)
      else delete globalThis[name]
    })
  }
  watchLive()
  const submit = (value='open') => form.onsubmit({preventDefault() {},submitter:{value}})
  open.onclick()
  field.value = 'https://one.example/?key=no'
  submit()
  assert.equal(saved.size,0)
  field.value = 'https://one.example/'
  submit()
  open.onclick()
  assert.equal(field.value,'https://one.example')
  assert.deepEqual(visits,['https://one.example'])
  field.value = 'https://two.example'
  submit('cancel')
  open.onclick()
  assert.equal(field.value,'https://one.example')
  field.value = 'https://two.example'
  submit()
  assert.deepEqual([...saved.values()],['https://two.example'])
  open.onclick()
  forget.onclick()
  assert.equal(saved.size,0)
  assert.equal(field.value,'')
  Object.defineProperty(globalThis,'localStorage',{configurable:true,get(){throw Error('blocked')}})
  open.onclick()
  field.value = 'https://three.example'
  submit()
  assert.equal(visits.at(-1),'https://three.example')
})
