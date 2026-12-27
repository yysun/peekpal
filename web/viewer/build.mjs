// Bundle the flight with local assets for offline, Pages and relay viewers.
import { dirname, resolve } from 'node:path'
import { build } from 'esbuild'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'

const hosted = process.argv.includes('--hosted')
const pages = process.argv.includes('--pages')
if (hosted && pages) throw Error('Build Pages and the private viewer separately')
const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8')
const font = 'node_modules/@fontsource-variable/nunito'
const map = read('../../app/plane/land.gd').replace(/#.*/g, '')
const data = {}
for (const name of ['LAND', 'LAKES', 'GROUND', 'PEAKS']) {
  const array = map.split('const ' + name + ' := ')[1].split('const ')[0]
  data[name] = JSON.parse(array.replace(/,\s*\]/g, ']'))
}
const cities = read('../../app/plane/cities.gd').split('const CITIES := ')[1]
data.cities = Object.entries(JSON.parse(cities.replace(/,\s*}/g, '}'))).map(([name, [lat, lon]]) => [
  name.split(',')[0],
  lat,
  lon,
])
const poses = hosted ? (await import('./capture.mjs')).capture() : null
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
    PAGES: JSON.stringify(pages),
    STUNTS: JSON.stringify(poses),
    HOSTED: JSON.stringify(hosted),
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
let template = read('src/page.html')
if (pages) {
  template = template
    .replace('<title>', '<meta name="referrer" content="no-referrer"><title>')
    .replace('</style>', () => read('src/pages.css') + '</style>')
    .replace(
      '<div class="tools">',
      `<div class="tools">
      <button id="watch"><svg aria-hidden="true" viewBox="0 0 24 24"><circle cx="12" cy="12" r="2" fill="currentColor"/><path d="M7 7a7 7 0 0 0 0 10M17 7a7 7 0 0 1 0 10M4 4a11 11 0 0 0 0 16M20 4a11 11 0 0 1 0 16"/></svg>Watch live</button>`,
    )
    .replace('</dialog>', () => '</dialog>' + read('src/destination.html'))
}
if (hosted) {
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
    .replace(
      '<div class="tools">',
      `<div class="tools">
    <button id="sound" aria-label="Sound effects" aria-pressed="false" title="Sound effects">
      <svg viewBox="0 0 24 24"><path d="M3 9v6h4l5 4V5L7 9z"/><path class="off" d="m16 10 5 5m0-5-5 5"/><path class="on" d="M16 9q3 3 0 6m3-9q6 6 0 12"/></svg>
    </button>`,
    )
    .replace('</footer>', '</footer><div id="audioNote" role="status"></div>')
    .replace('>DEMO<', '>LINKING<')
    .replace(
      'All activity is simulated offline.',
      'The Mac shares activity, headlines and topic names here. Headlines may include agent replies. Tap a headline to read the full update.',
    )
    .replace(
      'Tap a plane to give it the lead and watch it roll.',
      'New tasks and edits waggle the wings. The first successful command rolls the plane and the third loops it. A gust signals failure. Tap a plane for a stunt.',
    )
    .replace('<strong>N</strong> skips to the next update.', 'Updates continue while paused.')
    .replace('</style>', '.badge[data-live=true]{color:#073e40;background:#89ffcf}.badge{letter-spacing:.08em}</style>')
}
const html = template
  .replace('FONT_DATA', face)
  .replace('/* FLIGHT */', () => bundle.text)
  .replace('LICENSES', () => licenses)
const output = resolve(
  import.meta.dirname,
  pages ? '../dist/pages/index.html' : hosted ? '../relay/public/plane.html' : '../dist/offline/PeekPal.html',
)
mkdirSync(dirname(output), { recursive: true })
writeFileSync(output, html)
console.log(output, Buffer.byteLength(html), 'bytes')
