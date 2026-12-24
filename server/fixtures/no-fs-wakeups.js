// Test preload: simulate a platform that dropped every fs.watch notification.
import { EventEmitter } from 'node:events'
import fs from 'node:fs'
import { syncBuiltinESMExports } from 'node:module'

fs.watch = () => Object.assign(new EventEmitter(), { close() {} })
syncBuiltinESMExports()
