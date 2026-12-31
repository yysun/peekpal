// Every view opens in the packaged app.
import test from 'node:test'
import assert from 'node:assert/strict'
import { join } from 'node:path'
import { installed } from './godot.js'

test('the views', { concurrency: 4, timeout: 120000 }, async t => {
  const run = installed(t)
  await Promise.all([
    t.test('packaged models and sky match imported sources', async t =>
      assert.match(await run(t, ['--script', join(import.meta.dirname, 'kart-assets.gd')]), /Kart assets passed/)),
    ...['plane', 'voyage', 'kart', 'live-type'].map(view => t.test(view + ' opens', async t =>
      assert.match(await run(t, ['--quit-after', '5'], '--view=' + view), new RegExp(`^view ${view}$`, 'm')))),
    t.test('Mac music follows idle work across all views', { skip: process.platform !== 'darwin' }, async t =>
      assert.match(await run(t, ['--script', join(import.meta.dirname, 'idle_music_test.gd')], '--view=plane'), /Mac idle music passed/)),
    t.test('startup follows active model work', async t =>
      assert.match(await run(t, ['--script', join(import.meta.dirname, 'startup_test.gd')]), /startup status passed/)),
    t.test('headlines keep their order', async t =>
      assert.match(await run(t, ['--script', join(import.meta.dirname, 'headline_test.gd')]), /ordered headlines passed/)),
  ])
})
