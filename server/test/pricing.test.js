import test from 'node:test'
import assert from 'node:assert/strict'
import { estimateCost } from '../src/pricing.js'

const tokens = fields => ({ input: 0, cacheRead: 0, cacheWrite: 0, output: 0, thinking: 0, ...fields })
const near = (actual, expected) => assert.ok(Math.abs(actual - expected) < 1e-9, actual + ' is not ' + expected)

test('costs match hand-worked list prices', () => {
  // The published Opus 5.6 example: 10,000 uncached, 40,000 cached and 15,000 output tokens.
  near(estimateCost('claude-opus-5-6', tokens({ input: 10_000, cacheRead: 40_000, output: 15_000 })), 0.348)
  // Thinking is billed inside output, so reporting it changes nothing.
  near(estimateCost('claude-opus-5-6', tokens({ output: 15_000, thinking: 9_000 })), 0.3)
  near(estimateCost('claude-opus-5-6', tokens({ cacheWrite: 1_000_000 })), 5)
  near(estimateCost('claude-opus-5-6', tokens({ cacheWrite: 1_000_000 }), { longWrites: 1_000_000 }), 8)
  near(estimateCost('claude-opus-5-6', tokens({ output: 1_000_000 }), { multiplier: 2 }), 40)
  near(estimateCost('claude-haiku-4-5-20251001', tokens({ input: 1_000_000 })), 1)
})

test('a long prompt raises the rate for its whole request', () => {
  near(estimateCost('gpt-6.3-astra', tokens({ input: 272_000, output: 1000 })), 2.216)
  near(estimateCost('gpt-6.3-astra', tokens({ input: 1000, cacheRead: 299_000, output: 1000 })), 0.3152)
  near(estimateCost('claude-haiku-5-5', tokens({ input: 100_000 })), 0.01)
  near(estimateCost('claude-haiku-5-5', tokens({ input: 100_001 })), 0.0500005)
})

test('a model without a known price has no estimate', () => {
  for (const model of ['claude-opus-9', 'codex-auto-review', 'constructor', '', null, undefined]) {
    assert.equal(estimateCost(model, tokens({ input: 1000 })), null)
  }
})
