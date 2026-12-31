#!/usr/bin/env node
// Only the operator can approve a publisher. Environment setup is for
// the first connection, never replacement or automatic re-enrollment.
import { realpathSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { defaults, start } from './src/http.mjs'
import { openStore } from './src/store.mjs'

export { start }

const validCode = code => /^[A-F0-9]{4}(-[A-F0-9]{4}){2}$/.test(code)

function approve(code, replace = false) {
  const db = openStore(defaults.file)
  try {
    return db.approve(code, replace)
  } finally {
    db.close()
  }
}

if (process.argv[1] && realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  process.umask(0o077)
  const command = process.argv[2] || 'serve'
  if (command === 'serve') {
    const relay = await start()
    const code = process.env.PEEKPAL_APPROVE
    if (code) {
      const problem = validCode(code) ? approve(code) : 'Invalid code format.'
      if (problem) console.warn('PEEKPAL_APPROVE ignored. Check the code, expiry and database. Only the CLI can replace a publisher.')
      else console.log('First computer approved. Remove PEEKPAL_APPROVE after connecting.')
    }
    console.log('PeekPal relay listening at ' + relay.origin)
    for (const signal of ['SIGTERM', 'SIGINT']) process.once(signal, () => relay.close())
  } else if (command === 'approve') {
    const [, , , code, flag] = process.argv
    if (!validCode(code) || process.argv.length > 5 ||
        (flag !== undefined && flag !== '--replace')) {
      console.error('Usage: node server.mjs approve XXXX-XXXX-XXXX [--replace]')
      process.exitCode = 2
    } else {
      const problem = approve(code, flag === '--replace')
      if (problem) {
        console.error(problem)
        process.exitCode = 1
      } else console.log('Approved. Keep Settings open on the computer until it connects.')
    }
  } else if (['publisher', 'pair', 'forget'].includes(command)) {
    const db = openStore(defaults.file)
    try {
      const value = db[command]()
      if (value) process.stdout.write(value + '\n')
    } finally {
      db.close()
    }
  } else {
    console.error('Usage: peekpal-relay [serve|approve CODE [--replace]|publisher|pair|forget]')
    process.exitCode = 2
  }
}
