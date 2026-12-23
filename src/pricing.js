// Estimate what one model reply would cost at public API list prices. This is a comparison
// figure, not a bill. An unknown model has no estimate, so a missing price never looks free.
// Checked 23 December 2026:
//   https://platform.claude.com/docs/en/about-claude/pricing
//   https://developers.openai.com/api/docs/pricing

// USD per million tokens: input, cached input, output.
const rates = {
  'claude-fable-5-2': [8, 0.2, 40],
  'claude-fable-5-1': [10, 0.25, 50],
  'claude-fable-5': [10, 1, 50],
  'claude-opus-5-6': [4, 0.2, 20],
  'claude-opus-5-5': [4, 0.2, 20],
  'claude-opus-5': [5, 0.5, 25],
  'claude-opus-4-8': [5, 0.5, 25],
  'claude-sonnet-5-6': [2, 0.1, 10],
  'claude-sonnet-5-5': [2, 0.1, 10],
  'claude-sonnet-5': [2, 0.2, 10],
  'claude-sonnet-4-6': [3, 0.3, 15],
  'claude-haiku-5-5': [0.1, 0.01, 0.5],
  'claude-haiku-4-5': [1, 0.1, 5],
  'gpt-6.3-astra': [8, 0.4, 40],
  'gpt-6.2-astra': [8, 0.4, 40],
  'gpt-6.2-sol': [2, 0.1, 10],
  'gpt-6.1-sol': [2, 0.1, 10],
  'gpt-6.1-terra': [1, 0.05, 5],
  'gpt-6-astra': [10, 1, 50],
  'gpt-6-sol': [2, 0.2, 10],
  'gpt-6-luna': [0.1, 0.01, 0.5],
}

// A long prompt raises the rate for its whole request, so replies are priced one at a time.
function ratesFor(model, prompt) {
  const [input, cached, output] = rates[model]
  if (model === 'claude-haiku-5-5' && prompt > 100_000) return [0.5, 0.05, 2.5]
  if (model.startsWith('gpt-') && prompt > 272_000) return [input * 2, cached * 2, output * 1.5]
  return [input, cached, output]
}

// Claude charges double for fast mode and 10% more for US-only inference.
export function multiplier({ speed, geo }) {
  return (speed === 'fast' ? 2 : 1) * (geo === 'us' ? 1.1 : 1)
}

// Input excludes cached and cache-write tokens. Thinking is already part of output.
export function estimateCost(model, tokens, { longWrites = 0, multiplier = 1 } = {}) {
  const name = model?.replace(/-\d{8}$/, '')
  if (!Object.hasOwn(rates, name ?? '')) return null
  const { input, cacheRead, cacheWrite, output } = tokens
  const [inputRate, cachedRate, outputRate] = ratesFor(name, input + cacheRead + cacheWrite)
  const writes = (cacheWrite - longWrites) * 1.25 + longWrites * 2
  return ((input + writes) * inputRate + cacheRead * cachedRate + output * outputRate) * multiplier / 1e6
}
