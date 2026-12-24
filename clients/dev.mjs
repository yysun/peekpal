// Run one of the server's viewers on the project in this folder. Needs `npm run serve`.
import { existsSync, readdirSync, realpathSync } from 'node:fs'
import { join } from 'node:path'
import { port } from '../server/src/stream.js'
import { restartOnSave } from '../tools/restart.mjs'

const viewers = readdirSync(import.meta.dirname).filter(name => existsSync(join(import.meta.dirname, name, 'project.godot')))
const [name, ...extra] = process.argv.slice(2)
if (!viewers.includes(name)) {
  console.error('Choose a viewer: ' + viewers.join(', '))
  process.exit(1)
}
const app = '/Applications/Godot.app/Contents/MacOS/Godot'
const root = join(import.meta.dirname, name)
restartOnSave({ label: '[dev:client]', root, program: process.env.GODOT || (existsSync(app) ? app : 'godot'),
  args: ['--path', root, ...extra, '--', '--project=' + realpathSync(process.cwd()), '--port=' + port] })
