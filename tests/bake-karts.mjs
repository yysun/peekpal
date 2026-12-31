// Import the original models only in a disposable project. Ship the self-contained scenes.
import { spawnSync } from 'node:child_process'
import { copyFileSync, mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot, install, source } from './app.js'

const stage = mkdtempSync(join(tmpdir(), 'peekpal-karts-'))
try {
  install(stage)
  const scenes = ['kart/kit/race.scn', 'kart/kit/race-future.scn']
  for (const file of scenes) rmSync(join(stage, file), { force: true })
  function run(...args) {
    const { error, status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', stage, '--log-file', join(stage, 'bake.log'), ...args],
      { encoding: 'utf8', timeout: 60000 })
    if (error) throw error
    if (status !== 0 || /ERROR:/.test(stdout + stderr) || (args.includes('--script') && !stdout.includes('Kart assets passed')))
      throw Error('Failed to prepare Kart scenes\n' + stderr + stdout)
  }
  run('--import')
  const check = ['--script', join(import.meta.dirname, 'kart-assets.gd'), '--quit-after', '2']
  run(...check, '--', '--bake')
  run(...check)
  for (const file of scenes) copyFileSync(join(stage, file), join(source, file))
} finally {
  rmSync(stage, { recursive: true, force: true, maxRetries: 5 })
}
