// A clean copy of the skill, as an install would have it. Tests never import or run Godot in the source folder.
import { cpSync } from 'node:fs'
import { join } from 'node:path'

export const source = join(import.meta.dirname, '../skills/peekpal')
export const godot = process.env.GODOT || '/Applications/Godot.app/Contents/MacOS/Godot'
export const local = /(^|\/)(\.godot|\.DS_Store)(\/|$)|\.(uid|import)$/
export const install = target => cpSync(source, target, { recursive: true, filter: from => !local.test(from.slice(source.length)) })
