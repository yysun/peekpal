// What the skill should send to Ollama for the chats in the story tests, and how it merges replies.
// Recorded from the server that the skill replaced. After an intended change, edit fixtures/stories.json.
import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { source } from './skill.js'

export const { merged, ...recorded } = JSON.parse(readFileSync(join(import.meta.dirname, 'fixtures/stories.json'), 'utf8'))

// The prompt has one source, and each run has its own times. `logs` holds the rows read by the time of each request.
export const requests = (agent, logs) => recorded[agent].map((request, n) => {
  const [system, user] = request.messages
  const last = logs[n].trim().split('\n').map(row => JSON.parse(row)).findLast(row => !row.isSidechain)
  return { ...request, messages: [{ ...system, content: readFileSync(join(source, 'common/local-update.md'), 'utf8') },
    { ...user, content: user.content.replace('"TIME"', JSON.stringify(last.timestamp)) }] }
})
