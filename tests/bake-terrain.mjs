// Generate only the distributable land mesh. Keep editor metadata out of app/.
import { execFileSync } from 'node:child_process'
import { copyFileSync, mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot, install, source } from './app.js'

const stage = mkdtempSync(join(tmpdir(), 'peekpal-terrain-'))
try {
  install(stage)
  rmSync(join(stage, 'plane/terrain.res'), { force: true })
  execFileSync(godot, ['--headless', '--log-file', join(stage, 'bake.log'), '--path', stage, '--script', join(import.meta.dirname, 'terrain.gd'), '--', '--bake'],
    { stdio: 'inherit', timeout: 30000 })
  copyFileSync(join(stage, 'plane/terrain.res'), join(source, 'plane/terrain.res'))
} finally {
  rmSync(stage, { recursive: true, force: true, maxRetries: 5 })
}
