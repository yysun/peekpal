import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

// Package the project's own recordings independently of the initial page.
export function score(hosted) {
  const root = join(import.meta.dirname, '../../app/plane')
  const src = readFileSync(join(root, 'music.gd'), 'utf8')
  const read = (name) =>
    JSON.parse(
      src
        .split('const ' + name + ' := ')[1]
        .match(/^[\[{][\s\S]*?[\]}]/)[0]
        .replace(/,\s*([\]}])/g, '$1'),
    )
  const names = read('NAMES'),
    lufs = read('LOUDNESS'),
    trim = read('GAIN_DB'),
    titles = read('TITLES'),
    genres = read('GENRES')
  const output = join(import.meta.dirname, '../relay/public/music')
  const tracks = names.map((name, i) => ({
    title: genres[Math.floor(i / 3)] + ' · ' + (titles[name] ?? name.replace(/([a-z])([A-Z])/g, '$1 $2')),
    gain: 10 ** ((-26 - lufs[name] + (trim[name] ?? 0)) / 20),
  }))
  if (!hosted) {
    // The demo always flies. Embed only Working and Airshow to stay below 2 MB.
    const demo = tracks.slice(0, 3)
    for (const i of [1, 2]) demo[i].data = readFileSync(join(output, i + '.mp3')).toString('base64')
    return demo
  }
  mkdirSync(output, { recursive: true })
  names.forEach((name, i) => {
    const bytes = execFileSync(
      'ffmpeg',
      [
        '-nostdin',
        '-loglevel',
        'error',
        '-i',
        join(root, name + '.ogg'),
        '-ar',
        '32000',
        '-ac',
        '2',
        '-b:a',
        '80k',
        '-f',
        'mp3',
        'pipe:1',
      ],
      { maxBuffer: 2000000, timeout: 15000 },
    )
    writeFileSync(join(output, i + '.mp3'), bytes)
    tracks[i].hash = createHash('sha256').update(bytes).digest('hex')
  })
  return tracks
}
