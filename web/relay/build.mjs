// Embed only the live viewer and its fixed assets behind the Sites gateway.
import { installTypes } from './src/worker.mjs'
import { readFileSync, writeFileSync, mkdirSync, copyFileSync } from 'node:fs'
import { Script } from 'node:vm'
let page = readFileSync('public/plane.html', 'utf8')
if (process.argv.includes('--push')) {
  page = page
    .replace('<html lang="en">', '<html lang="en" data-relay-stream>')
    .replace("connect-src 'self';", "connect-src 'self' wss://*.chatgpt.site;")
}
new Script(page.split('<script>')[1].split('</script>')[0])
const install = Object.fromEntries(
  Object.keys(installTypes).map(path => [path, readFileSync('public' + path).toString('base64')]),
)
const music = Array.from({ length: 12 }, (_, i) => readFileSync('public/music/' + i + '.mp3').toString('base64'))
const schema = readFileSync('src/schema.mjs', 'utf8')
const worker = readFileSync('src/worker.mjs', 'utf8').replace(
  "import { lifetime, packet } from './schema.mjs'",
  () => schema,
)
mkdirSync('dist/server', { recursive: true })
mkdirSync('dist/.openai', { recursive: true })
copyFileSync('.openai/hosting.json', 'dist/.openai/hosting.json')
writeFileSync(
  'dist/server/index.js',
  'const INSTALL_ASSETS=' + JSON.stringify(install) + ';\n' +
  'const MUSIC=' + JSON.stringify(music) + ';\nconst PLANE_HTML=' + JSON.stringify(page) + ';\n' + worker,
)
