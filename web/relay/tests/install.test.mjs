// Exercise the packaged Sites module with no cloud account or real hosting metadata.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { pathToFileURL } from 'node:url'

test('Sites packages the live install files behind the same gateway as the viewer', async t => {
  const cwd = mkdtempSync(join(tmpdir(), 'peekpal-site-'))
  t.after(() => rmSync(cwd, { recursive: true, force: true }))
  for (const file of ['build.mjs', 'src', 'public'])
    cpSync(join(import.meta.dirname, '..', file), join(cwd, file), { recursive: true })
  mkdirSync(join(cwd, '.openai'))
  writeFileSync(join(cwd, '.openai/hosting.json'), '{}')
  writeFileSync(join(cwd, 'package.json'), '{"type":"module"}')
  execFileSync(process.execPath, ['build.mjs', '--push'], { cwd })
  const { default: worker } = await import(pathToFileURL(join(cwd, 'dist/server/index.js')))
  const get = path => worker.fetch(new Request(new URL(path, 'https://private.example/')), {})
  const root = await get('/')
  assert.equal(root.headers.get('cache-control'), 'private, no-store')
  const html = await root.text()
  assert.match(html, /data-relay-stream>/)
  assert.match(html, /rel="manifest" href=".\/manifest.webmanifest" crossorigin="use-credentials"/)
  assert.doesNotMatch(html, /serviceWorker|peekpal-demo/)
  const manifest = await get('/manifest.webmanifest')
  assert.equal(manifest.headers.get('content-type'), 'application/manifest+json')
  assert.equal(manifest.headers.get('cache-control'), 'private, no-store')
  const app = await manifest.json()
  assert.equal(app.name, 'PeekPal Live')
  assert.equal(app.display, 'standalone')
  assert.equal(app.start_url, './')
  assert.equal(app.scope, './')
  assert.deepEqual(app.icons.map(i => i.sizes), ['192x192', '512x512'])
  for (const icon of ['./plane-180.png', ...app.icons.map(i => i.src)]) {
    const image = await get(icon)
    assert.equal(image.headers.get('content-type'), 'image/png')
    assert.equal(image.headers.get('cache-control'), 'private, no-store')
    assert.deepEqual(Buffer.from(await image.arrayBuffer()), readFileSync(join(cwd, 'public', icon)))
  }
  for (const index of [14, 15, 16, 17, 18, 19, 20]) {
    const track = await get('/music/' + index)
    assert.equal(track.headers.get('content-type'), 'audio/mpeg')
    assert.deepEqual(Buffer.from(await track.arrayBuffer()), readFileSync(join(cwd, 'public/music/' + index + '.mp3')))
  }
  for (const path of ['/sw.js', '/plane.html', '/plane-200.png', '/music/21']) assert.equal((await get(path)).status, 404)
})
