// Render the real Plane scene without opening a live session. Requires Godot, FFmpeg and FFprobe.
import { execFileSync } from 'node:child_process'
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { godot, install } from './skill.js'

const dir = resolve(import.meta.dirname, '../recordings')
mkdirSync(dir, { recursive: true })
const temp = mkdtempSync(join(dir, '.stunts-'))
const app = join(temp, 'app'), movie = join(temp, 'show.avi'), mp4 = join(temp, 'show.mp4')
const output = join(dir, 'peekpal-stunts.mp4')
try {
  install(app)
  const settings = join(app, 'project.godot')
  writeFileSync(settings, readFileSync(settings, 'utf8').replace('viewport_height=1200', 'viewport_height=1080'))
  copyFileSync(join(import.meta.dirname, 'stunt_show.gd'), join(app, 'stunt_show.gd'))
  writeFileSync(join(app, 'show.tscn'), `[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://stunt_show.gd" id="1"]
[node name="Show" type="Node3D"]
script = ExtResource("1")
`)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { timeout: 60000 })
  const log = join(temp, 'show.log')
  console.log('Recording Plane at 30 fps. Log:', log)
  execFileSync(godot, ['--path', app, '--log-file', log, '--resolution', '1920x1080',
    '--fixed-fps', '30', '--disable-vsync', '--write-movie', movie, '--quit-after', '6000', 'res://show.tscn'],
    { stdio: 'inherit', timeout: 900000 })
  const text = readFileSync(log, 'utf8')
  const chapters = [...text.matchAll(/^CHAPTER (\d+) (.+)$/gm)]
  const end = Number(text.match(/^SHOW_END (\d+)/m)?.[1])
  if (!end || !chapters.length || /SCRIPT ERROR|ERROR:/.test(text)) throw Error('Incomplete stunt recording')
  const meta = join(temp, 'chapters.txt')
  writeFileSync(meta, ';FFMETADATA1\ntitle=PeekPal Stunts\n' + chapters.map(([, start, title], i) =>
    `[CHAPTER]\nTIMEBASE=1/30\nSTART=${i ? start : 0}\nEND=${chapters[i + 1]?.[1] ?? end}\ntitle=${title}\n`
  ).join(''))
  execFileSync('ffmpeg', ['-v', 'error', '-i', movie, '-i', meta, '-map', '0:v:0', '-map', '0:a:0', '-map_metadata', '1',
    '-map_chapters', '1', '-af', `volume=6dB,afade=t=in:d=0.15,afade=t=out:st=${end / 30 - 1.6}:d=1.6,alimiter=limit=0.85:level=false:latency=true`,
    '-c:a', 'aac', '-b:a', '256k', '-c:v', 'libx264', '-crf', '17', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', mp4],
    { stdio: 'inherit' })
  const info = JSON.parse(execFileSync('ffprobe', ['-v', 'error', '-show_chapters', '-show_streams', '-of', 'json', mp4]))
  const video = info.streams.find(s => s.codec_type === 'video')
  const audio = info.streams.find(s => s.codec_type === 'audio')
  if (!audio || audio.channels !== 2 || Math.abs(Number(audio.duration) - end / 30) > 0.1) throw Error('Audio verification failed')
  if (Math.abs(Number(video.nb_frames) - end) > 2 || info.chapters.length !== chapters.length ||
      info.chapters.some((c, i) => c.tags.title !== chapters[i][2])) throw Error('Video verification failed')
  renameSync(mp4, output)
  console.log(`${chapters.length} stunts saved to ${output}`)
} finally {
  rmSync(temp, { recursive: true, force: true })
}
