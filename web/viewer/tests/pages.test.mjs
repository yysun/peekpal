// Validate the exact artifact uploaded by the manual Pages workflow.
import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync, readdirSync } from 'node:fs'
import { Script } from 'node:vm'
import { relayOrigin } from '../src/pages.js'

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
    /connect-src|chatgpt\.site|appgprj_|OAI-Sites-Authorization|\/api\/(flight|stream)|data-relay-stream|type="password"|localStorage/,
  )
  new Script(html.split('<script>')[1].split('</script>')[0])
})
