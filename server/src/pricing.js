// Estimate what one model reply would cost at public API list prices. This is a comparison
// figure, not a bill. An unknown model has no estimate, so a missing price never looks free.
// Checked 23 December 2026:
//   https://platform.claude.com/docs/en/about-claude/pricing
//   https://developers.openai.com/api/docs/pricing

// USD per million tokens: input, cached input, output.
import rates from './rates.json' with { type: 'json' }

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
