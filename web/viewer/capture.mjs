import { execFileSync } from 'node:child_process'
import { copyFileSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot } from '../../tests/app.js'

// Godot only runs in a disposable directory during a hosted build.
export function capturePoses(source = join(import.meta.dirname, '../../app/plane')) {
  const root = mkdtempSync(join(tmpdir(), 'peekpal-poses-'))
  try {
    for (const file of ['crosswind.gd', 'stunts.gd', 'engine.gd', 'cues.gd'])
      copyFileSync(join(source, file), join(root, file))
    copyFileSync(join(import.meta.dirname, 'capture.gd'), join(root, 'capture.gd'))
    writeFileSync(join(root, 'project.godot'), 'config_version=5\n')
    execFileSync(
      godot,
      ['--headless', '--path', root, '--log-file', join(root, 'capture.log'), '--script', 'capture.gd'],
      { env: { PATH: process.env.PATH, HOME: root, TMPDIR: root }, timeout: 15000, stdio: 'pipe' },
    )
    return JSON.parse(readFileSync(join(root, 'poses.json')))
  } finally {
    rmSync(root, { recursive: true, force: true })
  }
}

export function capture(source = join(import.meta.dirname, '../../app/plane')) {
  const data = capturePoses(source)
  // Bake mono PCM so the phone doesn't need an Ogg decoder or a network request.
  for (const name of ['Message', 'Whoosh', 'Rush', 'Commit', 'Pop']) {
    data.audio[name.toLowerCase()] = execFileSync(
      'ffmpeg',
      [
        '-v',
        'error',
        '-nostdin',
        '-i',
        join(source, name + '.ogg'),
        '-ac',
        '1',
        '-ar',
        '22050',
        '-f',
        's16le',
        'pipe:1',
      ],
      { timeout: 10000 },
    ).toString('base64')
  }
  return data
}
