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
  // The CLI and web server share this database. Check and consume a
  // grant under the same lock so a delayed poll cannot undo a rotation.
  function transaction(action) {
    db.exec('BEGIN IMMEDIATE')
    try {
      const result = action()
      db.exec('COMMIT')
      return result
    } catch (error) {
      db.exec('ROLLBACK')
      throw error
    }
  }
  function activate(hash) {
    // A previous publisher must not leave an unused invitation behind.
    db.exec("DELETE FROM access WHERE role='pair' AND EXISTS (SELECT 1 FROM access WHERE role='publisher')")
    db.prepare("INSERT OR REPLACE INTO access VALUES('publisher',?,NULL)").run(hash)
    db.exec("DELETE FROM access WHERE role GLOB 'request:*' OR role='grant'; DELETE FROM flight")
  }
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
      transaction(() => activate(digest(token)))
      return token
    },
    requestPublisher(hash) {
      const code = randomBytes(6).toString('hex').toUpperCase().match(/.{4}/g).join('-')
      const now = Date.now()
      const inserted = db.prepare(`
        INSERT OR IGNORE INTO access SELECT ?,?,?
        WHERE (SELECT count(*) FROM access WHERE role GLOB 'request:*' AND expires>?) < 32
      `).run('request:' + code, hash, now + 300000, now)
      return inserted.changes ? code : null
    },
    approve(code, replace) {
      return transaction(() => {
        const role = 'request:' + code
        const request = db.prepare('SELECT * FROM access WHERE role=? AND expires>?').get(role, Date.now())
        if (!request) return 'Unknown or expired request. Check the code and PEEKPAL_DB.'
        if (!replace && db.prepare("SELECT 1 FROM access WHERE role='grant' AND expires>?").get(Date.now()))
          return 'Another computer is approved. Wait for its request to expire or repeat with --replace.'
        if (!replace && db.prepare("SELECT 1 FROM access WHERE role='publisher'").get())
          return 'A publisher exists. To disconnect it and clear the feed, repeat with --replace.'
        db.prepare("UPDATE OR REPLACE access SET role='grant' WHERE role=?").run(role)
        return null
      })
    },
    claim(token) {
      const hash = digest(token)
      const check = db.prepare("SELECT 1 FROM access WHERE role='grant' AND digest=? AND expires>?")
      if (this.canPublish(token)) return 200 // tolerate a lost success response
      if (!check.get(hash, Date.now())) {
        return db.prepare("SELECT 1 FROM access WHERE role GLOB 'request:*' AND digest=? AND expires>?")
          .get(hash, Date.now()) ? 202 : 410
      }
      return transaction(() => {
        if (!check.get(hash, Date.now())) return 410
        activate(hash)
        return 200
      })
    },
    canPublish(token) {
      return !!token && this.isPublisher(digest(token))
    },
    isPublisher(hash) {
      return !!db.prepare("SELECT 1 FROM access WHERE role='publisher' AND digest=?").get(hash)
    },
    invite(token) {
      // The operator can rotate the publisher from a second process.
      if (!this.canPublish(token)) return null
      return transaction(() => this.canPublish(token) ? this.pair() : null)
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
      db.exec(`DELETE FROM viewers; DELETE FROM access WHERE role='pair';
        UPDATE flight SET snapshot=json_remove(snapshot,'$.listenUntil','$.voice.line','$.git') WHERE snapshot!='null'`)
    },
    expire() {
      const now = Date.now()
      db.prepare('DELETE FROM access WHERE expires<=?').run(now)
      db.prepare('DELETE FROM viewers WHERE expires<=?').run(now)
      db.prepare(`UPDATE flight SET snapshot=json_patch(json_object('onChange',1,'listenUntil',json_extract(snapshot,'$.listenUntil')),
        json_object('project',json_extract(snapshot,'$.project'),'git',CASE WHEN json_extract(snapshot,'$.git.expires')>?
        THEN json_extract(snapshot,'$.git') END)) WHERE received<=? AND json_extract(snapshot,'$.onChange') AND json_extract(snapshot,'$.ready')`).run(now, now - lifetime)
      db.prepare("DELETE FROM flight WHERE received<=? AND json_extract(snapshot,'$.onChange') IS NULL").run(now - lifetime)
    },
    close() {
      db.close()
    },
  }
}
