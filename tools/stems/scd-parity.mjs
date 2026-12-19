// Column code that asks a number for .odd / .even when it may be a Float: only Integers know them, so the code throws
// and the column goes silent (the crash of 2026-12-18: acid-shakers' `b.odd` with b = (k / 16).floor, above
// Complexity 0.5). A heuristic, not a type checker: `x.odd`, `x.even`, `odd(x)` are flagged unless x is known to be an
// Integer. Known: integer literals; `.asInteger`, `.asInt`, `.size`, `.hash`, `div:`; `+ - * % mod: min: max:` of
// Integers; `.floor .ceil .round .trunc .abs .neg .clip .wrap .fold .max .min` of an Integer; the step number k of a
// column's notes function (`|col, k|`); the index of a do / collect / select … block and the counter of one over an
// Integer or an integer range; a name assigned one of these (names are scoped to their { } block and follow
// reassignment); an `x.isInteger` test earlier in the same statement. Comments, strings and symbols are left out.

const OPS = ['...', '..', '==', '!=', '<=', '>=', '**', '++', '??', '!?', '->', '<>', '<<', '>>']
const INT_ALWAYS = new Set(['asInteger', 'asInt', 'size', 'hash'])
const INT_KEEP = new Set(['floor', 'ceil', 'round', 'trunc', 'abs', 'neg', 'clip', 'wrap', 'fold', 'max', 'min'])
const INDEXED = new Set(['do', 'reverseDo', 'collect', 'select', 'reject', 'detect', 'detectIndex', 'any', 'every',
  'count', 'sum', 'collectInPlace'])
const INT = 'int', UNKNOWN = 'unknown', RANGE = 'range'

function tokenize(source) {
  const toks = []
  let i = 0
  const push = (t, v) => toks.push({ t, v })
  while (i < source.length) {
    const c = source[i], next = source[i + 1]
    if (/\s/.test(c)) { i++; continue }
    if (c === '/' && next === '/') { while (i < source.length && source[i] !== '\n') i++; continue }
    if (c === '/' && next === '*') { const end = source.indexOf('*/', i + 2); i = end < 0 ? source.length : end + 2; continue }
    if (c === '"' || c === "'") {
      i++
      while (i < source.length && source[i] !== c) i += source[i] === '\\' ? 2 : 1
      i++; push('atom', c); continue
    }
    if (c === '$') { i += 2; push('atom', '$'); continue }   // a character literal, which may be a quote
    if (c === '\\' && /[A-Za-z_]/.test(next ?? '')) {
      i++; while (/\w/.test(source[i] ?? '')) i++
      push('atom', '\\'); continue
    }
    const word = source.slice(i).match(/^~?[A-Za-z_]\w*/)
    if (word) {
      i += word[0].length
      if (source[i] === ':' && source[i + 1] !== ':') { i++; push('kw', word[0]) } else push('id', word[0])
      continue
    }
    const num = source.slice(i).match(/^\d+(\.\d+)?(e[+-]?\d+)?/)
    if (num) { i += num[0].length; push(num[1] || num[2] ? 'float' : 'int', num[0]); continue }
    const op = OPS.find(o => source.startsWith(o, i))
    if (op) { i += op.length; push('p', op); continue }
    i++; push('p', c)
  }
  return toks
}

function brackets(toks) {
  const match = new Array(toks.length), stack = []
  toks.forEach((tok, i) => {
    if (tok.t !== 'p') return
    if ('([{'.includes(tok.v)) stack.push(i)
    else if (')]}'.includes(tok.v) && stack.length) { const open = stack.pop(); match[open] = i; match[i] = open }
  })
  return match
}

// the start of the receiver chain (a name, number or group with its .methods, calls and indexes) that ends at `end`
function chainStart(toks, match, end) {
  let j = end
  while (j >= 0) {
    const tok = toks[j]
    let start
    if (tok.t === 'p' && (tok.v === ')' || tok.v === ']')) {
      const open = match[j]
      if (open === undefined) return j + 1
      const before = toks[open - 1]
      if (before && (before.t === 'id' || (tok.v === ']' && before.t === 'p' && (before.v === ')' || before.v === ']')))) {
        j = open - 1; continue
      }
      start = open
    } else if (['id', 'int', 'float', 'atom'].includes(tok.t)) start = j
    else return j + 1
    if (toks[start - 1]?.t === 'p' && toks[start - 1].v === '.') { j = start - 2; continue }
    return start
  }
  return 0
}

// the end (exclusive) of an expression starting at `from`: a , or ; at its own depth, or the enclosing bracket closing
function exprEnd(toks, match, from) {
  let j = from
  while (j < toks.length) {
    const tok = toks[j]
    if (tok.t === 'p' && '([{'.includes(tok.v) && match[j] !== undefined) { j = match[j] + 1; continue }
    if (tok.t === 'p' && (tok.v === ',' || tok.v === ';' || ')]}'.includes(tok.v))) return j
    j++
  }
  return j
}

function splitArgs(toks, match, from, to) {
  const args = []
  let j = from
  while (j < to) { const end = Math.min(exprEnd(toks, match, j), to); args.push([j, end]); j = end + 1 }
  return args
}

export function floatParityErrors(source) {
  const toks = tokenize(source)
  const match = brackets(toks)
  const scopes = [new Map()]
  const lookup = name => { for (let s = scopes.length - 1; s >= 0; s--) if (scopes[s].has(name)) return scopes[s].get(name); return UNKNOWN }
  const owner = name => {
    if (name.startsWith('~')) return scopes[0]
    for (let s = scopes.length - 1; s >= 0; s--) if (scopes[s].has(name)) return scopes[s]
    return scopes[scopes.length - 1]
  }
  const isP = (j, v) => toks[j]?.t === 'p' && toks[j].v === v

  // what an expression is: INT, RANGE (an integer range) or UNKNOWN
  function evaluate(from, to) {
    let j = from
    const operand = () => {
      const tok = toks[j]
      if (!tok || j >= to) return UNKNOWN
      let value
      if (isP(j, '-')) { j++; return operand() }
      if (tok.t === 'int') { value = INT; j++ }
      else if (tok.t === 'id') {
        if (isP(j + 1, '(') && match[j + 1] !== undefined) { value = UNKNOWN; j = match[j + 1] + 1 }   // a function call
        else { value = lookup(tok.v); j++ }
      } else if (isP(j, '(') && match[j] !== undefined) {
        const close = match[j]
        const inner = toks.slice(j + 1, close)
        value = inner.some(x => x.t === 'p' && x.v === '..')
          ? (inner.some(x => x.t === 'float' || (x.t === 'p' && x.v === '/')) ? UNKNOWN : RANGE)
          : evaluate(j + 1, close)
        j = close + 1
      } else if (tok.t === 'p' && '[{'.includes(tok.v) && match[j] !== undefined) { value = UNKNOWN; j = match[j] + 1 }
      else { value = UNKNOWN; j++ }
      // postfix: .method, .method(args), .method { block }, .(args), [index]
      while (j < to) {
        if (isP(j, '.') && toks[j + 1]?.t === 'id') {
          const method = toks[j + 1].v
          j += 2
          let args = []
          if (isP(j, '(') && match[j] !== undefined) { args = splitArgs(toks, match, j + 1, match[j]); j = match[j] + 1 }
          if (isP(j, '{') && match[j] !== undefined) { args.push(null); j = match[j] + 1 }
          if (INT_ALWAYS.has(method) || method === 'div') value = INT
          else if (INT_KEEP.has(method) && value === INT && args.every(a => a && evaluate(...a) === INT)) value = INT
          else value = UNKNOWN
        } else if (isP(j, '.') && isP(j + 1, '(') && match[j + 1] !== undefined) { value = UNKNOWN; j = match[j + 1] + 1 }
        else if (isP(j, '[') && match[j] !== undefined) { value = UNKNOWN; j = match[j] + 1 }
        else break
      }
      return value
    }
    let value = operand()
    while (j < to) {
      const tok = toks[j]
      const op = tok.t === 'kw' ? tok.v : tok.t === 'p' ? tok.v : null
      if (!op) return UNKNOWN
      j++
      const right = operand()
      if (op === 'div') value = INT
      else if (['+', '-', '*', '%', 'mod', 'min', 'max'].includes(op)) value = value === INT && right === INT ? INT : UNKNOWN
      else value = UNKNOWN
    }
    return value
  }

  const errors = []
  let paramsEnd = -1   // inside a block's |params| (defaults are not assignments)
  const flag = (from, to, method) => {
    const text = toks.slice(from, to).map(x => x.v).join('').replace(/\s+/g, ' ')
    errors.push(`"${text}.${method}": ${text} is not known to be an Integer (a heuristic); a Float has no ${method} ` +
      `and the column goes silent: write ${/^~?\w+$/.test(text) ? text : `(${text})`}.asInteger.${method}`)
  }
  const guarded = (from, to) => {
    if (to - from !== 1 || toks[from].t !== 'id') return false
    for (let j = from - 1; j >= 0 && !isP(j, ';'); j--) {
      if (toks[j].t === 'id' && toks[j].v === toks[from].v && isP(j + 1, '.') && toks[j + 2]?.v === 'isInteger') return true
    }
    return false
  }
  const check = (from, to, method) => {
    if (from < to && evaluate(from, to) !== INT && !guarded(from, to)) flag(from, to, method)
  }

  for (let i = 0; i < toks.length; i++) {
    const tok = toks[i]
    if (isP(i, '{')) {
      const scope = new Map()
      if (isP(i + 1, '|')) {
        const names = []
        let j = i + 2
        for (; j < toks.length && !isP(j, '|'); j++) {
          if (toks[j].t === 'id' && (isP(j - 1, '|') || isP(j - 1, ','))) names.push(toks[j].v)
        }
        paramsEnd = j
        names.forEach(name => scope.set(name, UNKNOWN))
        if (names[names.indexOf('col') + 1] === 'k' && names.includes('col')) scope.set('k', INT)   // the step number
        // a block given to .do / .collect …: the index, and the counter over an Integer or an integer range
        let m = i - 1
        if (isP(m, '(')) m--
        if (toks[m]?.t === 'id' && INDEXED.has(toks[m].v) && isP(m - 1, '.')) {
          if (names[1]) scope.set(names[1], INT)
          const recv = evaluate(chainStart(toks, match, m - 2), m - 1)
          if (names[0] && (recv === INT || recv === RANGE)) scope.set(names[0], INT)
        }
      }
      scopes.push(scope)
    } else if (isP(i, '}')) {
      if (scopes.length > 1) scopes.pop()
    } else if (tok.t === 'id' && tok.v === 'var') {
      for (let j = i + 1; j < toks.length;) {
        if (toks[j].t === 'id') scopes[scopes.length - 1].set(toks[j].v, UNKNOWN)
        j = exprEnd(toks, match, j)
        if (!isP(j, ',')) break
        j++
      }
    } else if (tok.t === 'id' && isP(i + 1, '=') && !isP(i - 1, '.') && i > paramsEnd) {
      owner(tok.v).set(tok.v, evaluate(i + 2, exprEnd(toks, match, i + 2)))
    } else if (isP(i, '.') && toks[i + 1]?.t === 'id' && ['odd', 'even'].includes(toks[i + 1].v) && i > 0) {
      check(chainStart(toks, match, i - 1), i, toks[i + 1].v)
    } else if (tok.t === 'id' && ['odd', 'even'].includes(tok.v) && !isP(i - 1, '.') && isP(i + 1, '(')
      && match[i + 1] !== undefined) {
      check(i + 2, match[i + 1], tok.v)
    }
  }
  return errors
}
