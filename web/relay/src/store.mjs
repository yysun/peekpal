// SQLite holds credential digests and the single current flight. Never store raw keys.
import { createHash, randomBytes } from 'node:crypto'
import { DatabaseSync } from 'node:sqlite'
import { mkdirSync, readFileSync } from 'node:fs'
import { dirname } from 'node:path'
import { lifetime } from './schema.mjs'

export const sessionSeconds = 30 * 86400
const digest = (value) => createHash('sha256').update(value).digest('hex')
const key = () => randomBytes(32).toString('hex')

export function openStore(file) {
  mkdirSync(dirname(file), { recursive: true, mode: 0o700 })
  const db = new DatabaseSync(file)
  db.exec('PRAGMA busy_timeout=3000; PRAGMA secure_delete=ON;')
  db.exec(
    readFileSync(new URL('../drizzle/0000_flight.sql', import.meta.url), 'utf8').replace(
      'CREATE TABLE flight',
      'CREATE TABLE IF NOT EXISTS flight',
    ),
  )
  db.exec(`
    CREATE TABLE IF NOT EXISTS access (
      role TEXT PRIMARY KEY, digest TEXT NOT NULL, expires INTEGER
    );
    CREATE TABLE IF NOT EXISTS viewers (
      digest TEXT PRIMARY KEY, expires INTEGER NOT NULL
    );
  `)
  // The existing flight handler uses just these two D1 statement operations.
  const statements = new Map()
  return {
    prepare(sql) {
      if (!statements.has(sql)) statements.set(sql, db.prepare(sql))
      const statement = statements.get(sql)
      return {
        bind: (...args) => ({
          first: () => statement.get(...args),
          run: () => ({ meta: statement.run(...args) }),
        }),
      }
    },
    publisher() {
      const token = key()
      db.prepare("INSERT OR REPLACE INTO access VALUES('publisher',?,NULL)").run(digest(token))
      db.exec('DELETE FROM flight')
      return token
    },
    canPublish(token) {
      return !!token && !!db.prepare("SELECT 1 FROM access WHERE role='publisher' AND digest=?").get(digest(token))
    },
    pair() {
      const code = randomBytes(8).toString('hex').toUpperCase()
      db.prepare("INSERT OR REPLACE INTO access VALUES('pair',?,?)").run(digest(code), Date.now() + 300000)
      return code.match(/.{4}/g).join('-')
    },
    accept(code) {
      const used = db
        .prepare("DELETE FROM access WHERE role='pair' AND digest=? AND expires>?")
        .run(digest(code.replace(/[ -]/g, '').toUpperCase()), Date.now())
      if (!used.changes) return null
      const session = key()
      db.prepare('INSERT INTO viewers VALUES(?,?)').run(digest(session), Date.now() + sessionSeconds * 1000)
      return session
    },
    viewer(session) {
      return (
        !!session && !!db.prepare('SELECT 1 FROM viewers WHERE digest=? AND expires>?').get(digest(session), Date.now())
      )
    },
    forget() {
      db.exec("DELETE FROM viewers; DELETE FROM access WHERE role='pair'")
    },
    expire() {
      const now = Date.now()
      db.prepare('DELETE FROM viewers WHERE expires<=?').run(now)
      db.prepare('DELETE FROM flight WHERE received<=?').run(now - lifetime)
    },
    close() {
      db.close()
    },
  }
}
