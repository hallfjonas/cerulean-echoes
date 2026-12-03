// Checks a binding (docs/features/bindings.md) as SuperCollider reads it (sc/lib/bindings.scd ~ce.bindMake): its
// target's form, source, mode and fields. Whether the target is a control of a track is the caller's (hasTarget).
export const SOURCES = { ramp: ['write', 'add'], sine: ['add'], drift: ['add'], steps: ['add'], duck: ['add'], gate: ['add'] }
const FIELDS = { ramp: ['to', 'over', 'curve'], sine: ['depth', 'rate', 'phase'], drift: ['depth', 'rate', 'seed'],
  steps: ['depth', 'rate', 'seed'], duck: ['depth', 'rate', 'phase'], gate: ['depth', 'rate', 'phase'] }
const COMMON = ['target', 'source', 'mode', 'until', 'quantize']
export const CURVES = ['lin', 'ease-in', 'ease-out', 'exp', 'hold']
const GLOBAL_CC = { fog: 20, thin: 28, tension: 36, master: 12 }
const ROW_CC = { k1: 12, k2: 20, k3: 28, level: 4 }

const number = x => typeof x === 'number' ? x : typeof x === 'string' && /^-?[0-9.]+$/.test(x) ? Number(x) : NaN
// bars from a number or "3b" (beats, 4 to a bar)
export const barsOf = x => typeof x === 'string' && /^[0-9.]+b$/.test(x) ? Number(x.slice(0, -1)) / 4 : number(x)

// A target's text as a control: { cc } (a knob or fader CC, Mode 2 + 48) or { page } (a page knob id), else null
export const targetOf = text => {
  const t = String(text ?? '').trim().toLowerCase()
  if (t in GLOBAL_CC) return { cc: GLOBAL_CC[t] }
  let m = /^([12]):([1-7]) (k[1-3]|level)$/.exec(t)
  if (m) return { cc: ROW_CC[m[3]] + Number(m[2]) + (m[1] === '2' ? 48 : 0) }
  if (/^[12]:[1-7] p[23] k[1-3]$/.test(t)) return { page: t }
  m = /^cc ([0-9]+)$/.exec(t)
  return m ? { cc: Number(m[1]) } : null
}

export const checkBinding = (binding, hasTarget = () => true) => {
  if (binding === null || typeof binding !== 'object' || Array.isArray(binding)) return ['a binding is an object']
  const { target, source, to, until } = binding
  const mode = binding.mode ?? (source === 'ramp' ? 'write' : 'add')
  const errors = [], control = targetOf(target)
  if (!control) errors.push(`target '${target}': '1:3 k1', '1:3 level', '1:3 p2 k1', fog, thin, tension, master or 'cc 21'`)
  else if (!hasTarget(control)) errors.push(`target '${target}' is not a control of the track`)
  if (!SOURCES[source]) return [...errors, 'source must be ramp, sine, drift, steps, duck or gate']
  if (!SOURCES[source].includes(mode)) errors.push(`${source} takes mode ${SOURCES[source].join(' or ')}`)
  const unknown = Object.keys(binding).filter(k => !COMMON.includes(k) && !FIELDS[source].includes(k))
  if (unknown.length) errors.push(`${source} has no ${unknown.join(', ')}`)
  if (source === 'ramp') {
    if (!(barsOf(binding.over) > 0)) errors.push('over must be bars > 0 (or beats: "3b")')
    if (binding.curve !== undefined && !CURVES.includes(binding.curve)) errors.push(`curve must be ${CURVES.join(', ')}`)
    if (mode === 'add' && !(Math.abs(number(to)) <= 1)) errors.push("a swell's to is -1..1")
    if (mode === 'write' && to !== 'default' && !/^[+-][0-9.]+$/.test(String(to)) && !(number(to) >= 0 && number(to) <= 1))
      errors.push('to must be 0..1, "+0.2", "-0.2" or "default"')
  } else {
    const depth = number(binding.depth)
    if (['duck', 'gate'].includes(source)) {
      if (!(depth !== 0 && Math.abs(depth) <= 1)) errors.push('depth must be -1..1, not 0 (negative: up)')
    } else if (!(depth > 0 && depth <= 1)) errors.push('depth must be 0..1')
    if (!(barsOf(binding.rate) > 0)) errors.push('rate must be bars > 0 (or beats: "3b")')
  }
  if (until !== undefined && !['release', 'never'].includes(until) && !(barsOf(until) > 0))
    errors.push('until must be bars, "release" or "never"')
  if (binding.quantize !== undefined && !(barsOf(binding.quantize) > 0)) errors.push('quantize must be bars > 0')
  return errors
}

// A release step's value: 'all', a binding's number, or a target
export const checkRelease = what => what === 'all' || /^[0-9]+$/.test(String(what)) || targetOf(what) !== null
  ? [] : [`release '${what}': 'all', a binding's number or a target`]
