// Validate the exact artifact uploaded by the Pages workflow.
import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync, readdirSync } from 'node:fs'
import { runInNewContext, Script } from 'node:vm'
import { relayOrigin, watchLive } from '../src/pages.js'

const dir = new URL('../../dist/pages/', import.meta.url)
const home = 'https://example.org/peekpal/'
const html = readFileSync(new URL('index.html', dir), 'utf8')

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
  assert.deepEqual(readdirSync(dir).sort(), [
    'index.html', 'manifest.webmanifest', 'plane-180.png', 'plane-192.png', 'plane-512.png', 'sw.js',
  ])
  assert.match(html, />DEMO</)
  assert.ok(html.includes('href="https://github.com/yysun/peekpal#quick-start">Get PeekPal</a>'))
  assert.ok(html.includes('href="https://github.com/yysun/peekpal#watch-remotely-with-chatgpt-sites">No relay yet?</a>'))
  assert.match(html, />Watch live<\/button>/)
  assert.match(html, /default-src 'none'/)
  assert.match(html, /referrer" content="no-referrer"/)
  assert.doesNotMatch(
    html,
    /connect-src|chatgpt\.site|appgprj_|OAI-Sites-Authorization|\/api\/(flight|stream)|data-relay-stream|type="password"/,
  )
})

test('the cached Pages document includes the flight, map, audio, font and licenses', () => {
  assert.ok(Buffer.byteLength(html) < 2_000_000)
  assert.ok(html.includes('id="music"') && html.includes('id="sound"'))
  assert.ok(!html.includes('id="voice"') && !html.includes('/music/'))
  assert.match(html, /data:font\/woff2;base64,[a-z0-9+/]{5000}/i)
  assert.match(html, /three\.js authors/)
  assert.match(html, /The Nunito Project Authors/)
  assert.doesNotMatch(html, /\bMAP_DATA\b|FONT_DATA|\/\* FLIGHT \*\//)
  const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/gi)]
  assert.equal(scripts.length, 1)
  new Script(scripts[0][1])
  assert.deepEqual([...html.matchAll(/<link rel="([^"]+)"/g)].map(match => match[1]), [
    'manifest', 'apple-touch-icon', 'icon',
  ])
  assert.doesNotMatch(html.replace(scripts[0][0], ''), /<(?:script|img|iframe|source)\b/i)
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

test('installed sample launches inside its Pages project with local icons', () => {
  assert.match(html, /rel="manifest" href="\.\/manifest.webmanifest"/)
  assert.match(html, /manifest-src 'self'; worker-src 'self'/)
  assert.match(html, /rel="apple-touch-icon" href=".\/plane-180.png"/)
  const manifest = JSON.parse(readFileSync(new URL('manifest.webmanifest', dir)))
  assert.equal(manifest.name, 'PeekPal Demo')
  assert.equal(manifest.display, 'standalone')
  for (const path of [manifest.start_url, manifest.scope]) assert.equal(new URL(path, home).href, home)
  assert.deepEqual(manifest.icons.map(i => i.sizes), ['192x192', '512x512'])
  for (const icon of [...manifest.icons, { src: './plane-180.png', sizes: '180x180' }]) {
    const png = readFileSync(new URL(icon.src, dir))
    assert.equal(png.toString('ascii', 1, 4), 'PNG')
    assert.equal(png.readUInt32BE(16) + 'x' + png.readUInt32BE(20), icon.sizes)
  }
})

test('only complete sample navigations replace the last working demo', async () => {
  const listeners = {}
  let served = html, saved, blocked = false
  const cache = {
    async put(url, response) {
      if (blocked) throw Error('quota')
      saved = { url, text: await response.text() }
    },
  }
  const requests = []
  runInNewContext(readFileSync(new URL('sw.js', dir), 'utf8'), {
    URL,
    self: { registration: { scope: home }, addEventListener: (name, fn) => { listeners[name] = fn } },
    caches: {
      open: async () => cache,
      match: async (url, options) => {
        assert.equal(options.cacheName, 'peekpal-demo:' + home)
        assert.equal(url, saved.url)
        return new Response(saved.text)
      },
    },
    fetch: async (url, options) => {
      requests.push([url, options.credentials, options.redirect, options.cache])
      if (!served) throw Error('offline')
      return new Response(served, { status: served === 'failure' ? 503 : 200, headers: { 'Content-Type': 'text/html' } })
    },
  })
  const navigate = (url = home, mode = 'navigate', method = 'GET') => {
    let result
    listeners.fetch({ request: { url, method, mode }, respondWith: p => { result = p } })
    return result
  }
  for (const url of [home + 'api/flight', home + '?key=secret', 'https://example.org/', 'https://relay.example/'])
    assert.equal(navigate(url), undefined)
  assert.equal(navigate(home, 'cors'), undefined)
  assert.equal(navigate(home, 'navigate', 'POST'), undefined)
  assert.equal(requests.length, 0)
  let pending
  const waitUntil = p => { pending = p }
  listeners.install({ waitUntil })
  await pending
  assert.equal(saved.text, html)
  const newer = html.replace('<html', '<html data-new')
  served = newer
  listeners.message({ data: 'refresh', waitUntil })
  await pending
  assert.equal(saved.text, newer)
  for (served of [null, 'failure', '<title>Sign in</title>', html.slice(0, -10)]) {
    assert.ok((await (await navigate(home + 'index.html')).text()) === newer)
    assert.ok(saved.text === newer)
  }
  blocked = true
  served = html
  assert.ok((await (await navigate()).text()) === html)
  assert.ok(saved.text === newer)
  assert.deepEqual(requests, Array(7).fill([home, 'omit', 'error', 'no-cache']))
})
