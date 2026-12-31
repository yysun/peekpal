// A clean copy of the app, as an install would have it. Tests never import or run Godot in the source folder.
import { cpSync } from 'node:fs'
import { join } from 'node:path'
import { resolveEngine } from 'godotpal'

export const source = join(import.meta.dirname, '../app')
export const godot = process.env.GODOT || await resolveEngine()
export const local = /(^|[\\/])(\.godot|\.DS_Store)([\\/]|$)|\.(uid|import)$/
export const install = target => cpSync(source, target, { recursive: true, filter: from => !local.test(from.slice(source.length)) })
