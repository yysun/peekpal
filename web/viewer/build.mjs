// Bundle the flight with local assets for the Pages demo and private relay.
import { dirname, resolve } from 'node:path'
import { build } from 'esbuild'
import { bursts, modes } from './modes.mjs'
import { score } from './score.mjs'
import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'

const [target, ...extra] = process.argv.slice(2)
if (extra.length || !['--pages', '--hosted'].includes(target)) throw Error('Choose --pages or --hosted')
const hosted = target === '--hosted'
const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8')
const font = 'node_modules/@fontsource-variable/nunito'
const map = read('../../app/plane/land.gd').replace(/#.*/g, '')
const data = {}
for (const name of ['LAND', 'LAKES', 'GROUND', 'PEAKS', 'NAMES']) {
  const array = map.split('const ' + name + ' := ')[1].split('const ')[0]
  data[name] = JSON.parse(array.replace(/,\s*\]/g, ']'))
}
const [large, cities] = read('../../app/plane/cities.gd').split('const MAJOR := ')[1].split('const CITIES := ')
const major = new Set(JSON.parse(large.replace(/#.*/g, '').replace(/,\s*\]/g, ']')))
data.cities = Object.entries(JSON.parse(cities.replace(/,\s*}/g, '}'))).map(([name, [lat, lon]]) => [
  name.split(',')[0],
  lat,
  lon,
  major.has(name),
])
const poses = hosted ? (await import('./capture.mjs')).capture() : { audio: JSON.parse(read('cues.json')) }
// The Pages demo uses the captured Godot sounds without needing a local Godot install.
if (hosted) writeFileSync(new URL('cues.json', import.meta.url), JSON.stringify(poses.audio))

const {
  outputFiles: [bundle],
} = await build({
  absWorkingDir: import.meta.dirname,
  entryPoints: ['src/flight.js'],
  bundle: true,
  minify: true,
  write: false,
  target: 'es2020',
  legalComments: 'none',
  define: {
    SCORE: JSON.stringify(score(hosted)),
    STUNTS: JSON.stringify(poses),
    HOSTED: JSON.stringify(hosted),
    FLIGHT_MODES: JSON.stringify(modes),
    AIRFLOW_BURSTS: JSON.stringify(bursts),
    MAP_DATA: JSON.stringify(data),
  },
})
const licenses = [
  '../../LICENSE',
  'node_modules/three/LICENSE',
  font + '/LICENSE',
  ...['d3-contour', 'd3-array', 'internmap'].map((name) => 'node_modules/' + name + '/LICENSE'),
]
  .map(read)
  .join('\n')
const face = readFileSync(resolve(import.meta.dirname, font, 'files/nunito-latin-wght-normal.woff2')).toString('base64')
function installable(html, privateViewer) {
  const credentials = privateViewer ? ' crossorigin="use-credentials"' : ''
  return html
    .replace('img-src data:', "img-src data: 'self'; manifest-src 'self'" + (privateViewer ? '' : "; worker-src 'self'"))
    .replace('<title>', `<link rel="manifest" href="./manifest.webmanifest"${credentials}>
<link rel="apple-touch-icon" href="./plane-180.png">
<link rel="icon" href="./plane-192.png">
<meta name="theme-color" content="#0b4dac">
<title>`)
}

let template = installable(read('src/page.html'), hosted)
if (!hosted) {
  template += '<!-- peekpal-demo -->'
  template = template
    .replace('<title>', '<meta name="referrer" content="no-referrer"><title>')
    .replace('</style>', () => read('src/pages.css') + '</style>')
    .replace(
      '<div class="tools">',
      `<div class="tools">
      <button id="watch"><svg aria-hidden="true" viewBox="0 0 24 24"><circle cx="12" cy="12" r="2" fill="currentColor"/><path d="M7 7a7 7 0 0 0 0 10M17 7a7 7 0 0 1 0 10M4 4a11 11 0 0 0 0 16M20 4a11 11 0 0 1 0 16"/></svg>Watch live</button>`,
    )
    .replace('</dialog>', () => '</dialog>' + read('src/destination.html'))
} else {
  template = template
    .replace("default-src 'none';", "default-src 'none'; connect-src 'self'; media-src 'self' blob:;")
    .replace('Plane demo', 'Plane live')
    .replace('</style>', () => read('src/story.css') + '</style>')
    .replace(
      '<h1 id="title"></h1>',
      '<h1><button id="headline" aria-haspopup="dialog" title="Read full headline and topics" disabled><span id="title"></span><span id="topics"></span></button></h1>',
    )
    .replace(
      '</dialog>',
      `</dialog>
<dialog id="reading" aria-labelledby="fullTitle">
  <h2 id="fullTitle" tabindex="-1" autofocus></h2>
  <ul id="fullTopics"></ul>
  <form method="dialog"><button>Back to flight</button></form>
</dialog>`,
    )
    .replace('Formation roll (A)', 'Airshow (A)')
    .replace('starts a formation roll.', 'toggles the airshow.')
    .replace('>DEMO<', '>LINKING<')
    .replace(
      'All activity is simulated offline.',
      'The Mac shares activity, elapsed time, token counts, estimated cost, headlines and topic names here. Updates can include up to 300 characters of the agent reply. Tap a summary to see the original wording. Tap again to return. Tap a topic to read the full headline and topics. Tap the speaker to adjust Effects, Music and Voice. Drag to 0% to turn a channel off. Any higher level turns it on. Tap its icon to mute or restore the last volume. This browser remembers the switches and levels. The waveform turns green during speech. At 0%, Voice stops requesting speech.',
    )
    .replace(
      'Tap a plane to give it the lead and watch it roll.',
      'New tasks and edits waggle the wings. The first successful command rolls the plane and the third loops it. A gust signals failure. Tap a plane for a stunt.',
    )
    .replace('<strong>N</strong> skips to the next update.', 'Updates continue while paused.')
    .replace('</style>', '.badge[data-live=true]{color:#073e40;background:#89ffcf}.badge{letter-spacing:.08em}</style>')
}
template = template
  .replace('</style>', () => read('src/audio.css') + '</style>')
  .replace(
    'All activity is simulated offline.',
    'All activity is simulated offline. Tap the speaker in the bottom bar, then the propeller for engine and stunt sounds and the note for music. This browser remembers your choices.',
  )
  .replace("default-src 'none'; script-src", "default-src 'none'; media-src 'self' blob:; script-src")
  .replace(/<!-- VOLUME (\w+) (\w+) -->/g, (_, id, name) => hosted ? `<label for="${id}Volume">${name}</label>
      <input type="range" id="${id}Volume" min="0" max="100" value="0" aria-label="${name} volume">
      <span aria-hidden="true">0%</span>` : '')
  .replace('<!-- VOICE -->', hosted ? `<button id="voice" title="Spoken headlines" aria-label="Spoken headlines" aria-pressed="false">
    <svg viewBox="0 0 24 24"><path d="M3 10v4m4.5-8v12M12 3v18m4.5-14v10M21 10v4"/></svg></button>` : '')

const html = template
  .replace('FONT_DATA', face)
  .replace('/* FLIGHT */', () => bundle.text)
  .replace('LICENSES', () => licenses)
const output = resolve(import.meta.dirname, hosted ? '../relay/public/plane.html' : '../dist/pages/index.html')
mkdirSync(dirname(output), { recursive: true })
if (!hosted) {
  for (const size of [180, 192, 512]) {
    const icon = 'plane-' + size + '.png'
    copyFileSync(resolve(import.meta.dirname, '../relay/public', icon), resolve(dirname(output), icon))
  }
  copyFileSync(resolve(import.meta.dirname, 'src/sw.js'), resolve(dirname(output), 'sw.js'))
}
const name = hosted ? 'PeekPal Live' : 'PeekPal Demo'
const manifest = {
  name, short_name: name, start_url: './', scope: './', display: 'standalone',
  background_color: '#3180cf', theme_color: '#0b4dac',
  icons: [192, 512].map(size => ({
    src: './plane-' + size + '.png', sizes: size + 'x' + size, type: 'image/png',
  })),
}
writeFileSync(resolve(dirname(output), 'manifest.webmanifest'), JSON.stringify(manifest, null, 2) + '\n')
writeFileSync(output, html)
console.log(output, Buffer.byteLength(html), 'bytes')
