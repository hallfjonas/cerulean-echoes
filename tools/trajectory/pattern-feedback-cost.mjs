// What the pattern feedback's requests to Claude use (docs/features/pattern-feedback.md, "What it costs"): tokens and US dollars as Claude Code
// reports them with every answer. The dollars are its own estimate at list price, not a bill. Kept in the history file, one line per
// press of Generate, also when it failed: { type: 'cost', at, of, round, ok, requests, unreported, model, input, cacheRead, cacheWrite, output, usd }
const TOKENS = ['input', 'cacheRead', 'cacheWrite', 'output']
const number = value => Number.isFinite(value) && value > 0 ? value : 0
const sumOf = (list, key) => list.reduce((sum, x) => sum + number(x[key]), 0)
const cents = usd => Math.round(usd * 1e6) / 1e6

// Claude Code's answer (--output-format json) → what it used; null when it says nothing about it
export const usageOf = answer => {
  const models = Object.entries(answer?.modelUsage ?? {}), usage = answer?.usage
  if (!models.length && !usage) return null
  // modelUsage holds every request of the call, usage only the main ones
  const all = models.length
    ? models.map(([, m]) => ({ input: m.inputTokens, cacheRead: m.cacheReadInputTokens, cacheWrite: m.cacheCreationInputTokens, output: m.outputTokens }))
    : [{ input: usage.input_tokens, cacheRead: usage.cache_read_input_tokens, cacheWrite: usage.cache_creation_input_tokens, output: usage.output_tokens }]
  const priced = Number.isFinite(answer.total_cost_usd) && models.every(([, m]) => m.costBasis !== 'unknown')
  return { model: models.map(([name]) => name).join(' + '), ...Object.fromEntries(TOKENS.map(key => [key, sumOf(all, key)])), usd: priced ? answer.total_cost_usd : null }
}
// the requests of one round as one: a null = a request that ended without saying what it used. usd: null when no request has a price
export const addUsage = list => {
  const known = list.filter(Boolean), priced = known.filter(u => u.usd !== null)
  return { requests: list.length, unreported: list.length - priced.length, model: [...new Set(known.map(u => u.model).filter(Boolean))].join(' + '),
    ...Object.fromEntries(TOKENS.map(key => [key, sumOf(known, key)])), usd: priced.length ? cents(sumOf(priced, 'usd')) : null }
}

const total = list => ({ rounds: list.length, failed: list.filter(e => !e.ok).length, unreported: sumOf(list, 'unreported'),
  ...Object.fromEntries(TOKENS.map(key => [key, sumOf(list, key)])), usd: cents(sumOf(list, 'usd')) })
// today and this month are the computer's own calendar
export const costTotals = (events, now) => {
  const all = events.filter(e => e.type === 'cost'), today = new Date(now)
  const month = all.filter(e => { const at = new Date(e.at); return at.getFullYear() === today.getFullYear() && at.getMonth() === today.getMonth() })
  return { today: total(month.filter(e => new Date(e.at).getDate() === today.getDate())), month: total(month), all: total(all) }
}
// a round's requests: one press of Generate, or every swap with words of a column
export const roundCost = (events, round) => {
  const list = events.filter(e => e.type === 'cost' && e.round === round)
  return list.length < 2 ? list[0] ?? null : { ...addUsage(list), requests: sumOf(list, 'requests'), unreported: sumOf(list, 'unreported') }
}
