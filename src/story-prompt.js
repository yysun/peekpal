import { readFileSync } from 'node:fs'
import { basename } from 'node:path'
import { readProjectEvidence } from './project-evidence.js'

const conversationBudget = 72 * 1024

function excerpt({ kind, text }, limit = kind === 'progress' ? 1600 : 4800) {
  if (text.length <= limit) return { kind, text }
  const head = text.slice(0, limit * 0.75)
  const tail = text.slice(-limit * 0.25)
  return { kind, text: (head + '\n[…excerpt shortened…]\n' + tail).toWellFormed(), shortened: true }
}

function conversationEvidence(sessions) {
  const recent = [...sessions]
    .sort((a, b) => Date.parse(b.updatedAt) - Date.parse(a.updatedAt))
    .map(({ id, state, updatedAt, partial, earlier, commands, edits, files, entries = [] }) => {
      const messages = entries.filter(entry => ['user', 'progress', 'answer'].includes(entry.kind))
      return {
        session: id, state, updatedAt, historyIncomplete: Boolean(partial || earlier), commands, edits, files,
        messages, selected: [],
      }
    })
  const candidates = recent.flatMap(session => session.messages.map((entry, index) => ({
    session, entry, index, distance: session.messages.length - index - 1,
  })))
  // Requests and answers often carry decisions even when later progress fills the feed.
  candidates.sort((a, b) => Number(a.entry.kind === 'progress') - Number(b.entry.kind === 'progress') ||
    a.distance - b.distance)
  let budget = conversationBudget
  for (const { session, entry, index } of candidates) {
    const message = excerpt(entry)
    const size = Buffer.byteLength(JSON.stringify(message))
    if (size > budget) continue
    budget -= size
    session.selected.push({ index, message })
  }
  return recent.map(({ messages, selected, ...session }) => ({
    ...session,
    omittedMessages: messages.length - selected.length,
    messages: selected.sort((a, b) => a.index - b.index).map(({ message }) => message),
  }))
}

export function storyInstructions() {
  return readFileSync(new URL('../prompts/project-update.md', import.meta.url), 'utf8').trimEnd()
}

export function storyChatEvidence(snapshot) {
  return {
    sessionsLoading: snapshot.loading,
    sessionsUnavailable: snapshot.unavailable,
    sessions: conversationEvidence(snapshot.sessions),
  }
}

const visible = ({ kind }) => kind === 'user' || kind === 'progress' || kind === 'answer'

export function storyChatDigest(snapshot, hasPrevious) {
  const sessions = []
  let budget = 12 * 1024
  const changed = new Set(snapshot.changedSessions)
  const ordered = [...snapshot.sessions].sort((a, b) => Number(changed.has(b.id)) - Number(changed.has(a.id)))
  for (const { id, state, updatedAt, appendedMessages, entries, partial, earlier, commands, edits, files } of ordered) {
    const history = entries.filter(visible)
    const messages = []
    if (changed.has(id) || !hasPrevious) {
      const appended = new Set(appendedMessages)
      const newMessages = history.filter(entry => appended.has(entry.id))
      const candidates = [newMessages.findLast(entry => entry.kind === 'user'),
        newMessages.findLast(entry => entry.kind === 'answer'),
        history.findLast(entry => entry.kind === 'user'), history.findLast(entry => entry.kind === 'answer'),
        ...newMessages.toReversed().filter(entry => entry.kind !== 'progress').slice(0, 6),
        newMessages.findLast(entry => entry.kind === 'progress')]
      const seen = new Set()
      for (const entry of candidates) {
        if (!entry || seen.has(entry.id)) continue
        seen.add(entry.id)
        const message = { id: entry.id, appended: appended.has(entry.id), ...excerpt(entry, 1000) }
        const bytes = Buffer.byteLength(JSON.stringify(message))
        if (bytes > budget) continue
        budget -= bytes
        messages.push(message)
      }
    }
    sessions.push({ session: id, state, updatedAt, commands, edits, files,
      historyIncomplete: Boolean(partial || earlier), omittedMessages: history.length - messages.length,
      messages: messages.sort((a, b) => a.id - b.id) })
  }
  return { sessions, sessionsUnavailable: snapshot.unavailable, changedSessions: snapshot.changedSessions,
    appendedEvidence: snapshot.appendedEvidence }
}

export function storyChatHistory(snapshot, { session, before, query }) {
  const match = snapshot.sessions.find(entry => entry.id === session)
  if (!match) return { session, unavailable: true }
  const history = match.entries.filter(entry => visible(entry) && (before === undefined || entry.id < before))
  const matching = query ? history.filter(entry => entry.text.toLowerCase().includes(query.toLowerCase())) : history
  const messages = []
  let budget = 14 * 1024
  for (const entry of matching.toReversed()) {
    const message = { id: entry.id, ...excerpt(entry, 2400) }
    const bytes = Buffer.byteLength(JSON.stringify(message))
    if (bytes > budget || messages.length === 20) break
    budget -= bytes
    messages.unshift(message)
  }
  return { session, messages, historyIncomplete: Boolean(match.partial || match.earlier),
    ...(matching.length > messages.length && { olderBefore: messages[0].id }) }
}

export async function buildStoryPrompt(project, snapshot) {
  const evidence = {
    projectName: basename(project),
    workspace: project,
    capturedAt: new Date().toISOString(),
    ...await readProjectEvidence(project),
    ...storyChatEvidence(snapshot),
  }
  return storyInstructions() + '\n\n## Evidence from PeekPal\n\n' + JSON.stringify(evidence, null, 2) + '\n'
}
