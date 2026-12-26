// Claude Code PreToolUse hook (Bash, WebFetch, GitHub MCP tools): text on this repo's GitHub page reaches Claude only when
// trusted people wrote all of it (.claude/trusted-people.json). A read of an issue, a pull request, its comments or its
// code (pull/<n>/head) is refused while someone else wrote part of it, and also when the authors cannot be looked up.
// It protects against reading hostile text by accident; it does not hold back a session that tries to get around it.
// Not covered: other repositories, the web, and pull request events that a cloud session receives by itself.
import { fileURLToPath } from 'url'
import { LISTS, isTrusted, readList, readThread, repo } from './github-trust.mjs'

const REPO = repo.toLowerCase()
const ALL_LISTS = Object.keys(LISTS)
const matches = (text, pattern) => [...text.matchAll(pattern)].map(match => match[1])

// what a piece of text (a command, a URL) reads: { threads: [numbers], lists: [names in LISTS] }
function readsInText(text) {
  const threads = new Set(), lists = new Set()
  // GitHub addresses, API routes and gh's {owner}/{repo} form; another repository's are left alone
  const routes = /(?:repos\/|github\.com\/)([\w.{}:-]+\/[\w.{}:-]+)((?:\/[\w.-]+)*)/g
  for (const [, name, rest] of text.matchAll(routes)) {
    const own = name.toLowerCase().replace(/\.git$/, '') === REPO || /^(\{owner\}|:owner)\//.test(name)
    if (!own) continue
    const [area, id] = rest.split('/').slice(1)
    if (['issues', 'pulls', 'pull'].includes(area)) {
      if (/^\d+$/.test(id ?? '')) threads.add(Number(id))
      else if (id === 'comments') lists.add(area === 'issues' ? 'comments' : 'reviewComments')
      else if (id === 'events') ALL_LISTS.forEach(list => lists.add(list))
      else lists.add('threads')
    } else if (area === 'comments' || (['commits', 'commit'].includes(area) && /\/comments\b/.test(rest))) lists.add('commitComments')
    else if (area === 'events') ALL_LISTS.forEach(list => lists.add(list))
  }
  if (/\bgh\s+api\b.*\bsearch\/issues\b/s.test(text)) lists.add('threads')
  return { threads, lists }
}

function readsInCommand(command) {
  const found = { threads: new Set(), lists: new Set() }
  // each command of a chain by itself, so that a write does not hide a read next to it
  for (const part of command.split(/&&|\|\||[;\n|]/)) {
    const otherRepo = /(?:\s-R\s*|\s--repo[= ])["']?([\w.-]+\/[\w.-]+)/.exec(part)?.[1]
    if (/\bgh\s/.test(part) && otherRepo && otherRepo.toLowerCase() !== REPO) continue
    // the answer to a write holds only what was written
    const writes = /(?:-X|--method)[= ]*["']?(?:POST|PUT|PATCH|DELETE)\b/.test(part)
    if (/\b(?:gh\s+api|curl|wget)\b/.test(part) && !writes) {
      const { threads, lists } = readsInText(part)
      threads.forEach(number => found.threads.add(number))
      lists.forEach(list => found.lists.add(list))
    }
    const [, verb, rest] = /\bgh\s+(?:pr|issue)\s+(\w+)(.*)/s.exec(part) ?? []
    if (['view', 'diff', 'checkout', 'co', 'checks', 'merge'].includes(verb)) {
      const number = /(?:^|\s|#|\/)(\d+)\b/.exec(rest)?.[1]
      if (number) found.threads.add(Number(number))
      else found.lists.add('threads')
    } else if (['list', 'status'].includes(verb)) found.lists.add('threads')
    if (/\bgh\s+search\s+(?:issues|prs)\b/.test(part)) found.lists.add('threads')
    if (/\bgit\b.*\b(?:fetch|pull)\b/.test(part)) {
      matches(part, /\bpull\/(\d+)\//g).forEach(number => found.threads.add(Number(number)))
      if (/\bpull\/\*/.test(part)) found.lists.add('threads')
    }
  }
  return found
}

function readsInMcpCall(tool, input) {
  const name = tool.split('__').pop()
  if (!/^(?:get|list|search|read|pull_request_read|issue_read)/.test(name) || !/issue|pull|pr\b|comment|review|discussion/.test(name)) return null
  if (input.owner && `${input.owner}/${input.repo}`.toLowerCase() !== REPO) return null
  const number = input.issue_number ?? input.pull_number ?? input.pullNumber ?? input.number
  return number ? { threads: new Set([Number(number)]), lists: new Set() } : { threads: new Set(), lists: new Set(ALL_LISTS) }
}

export function findReads(tool, input = {}) {
  const reads = tool === 'Bash' ? readsInCommand(input.command ?? '')
    : tool === 'WebFetch' ? readsInText(input.url ?? '') : readsInMcpCall(tool, input)
  return { threads: [...reads?.threads ?? []], lists: [...reads?.lists ?? []] }
}

// the reason to refuse, or null. Never quotes the text itself.
export async function refusal({ threads, lists }, get) {
  const where = []
  await Promise.all([
    ...threads.map(async number => {
      const { issue, comments, reviews, reviewComments } = await readThread(number, get)
      if (![issue, ...comments, ...reviews, ...reviewComments].every(isTrusted)) where.push(`#${number}`)
    }),
    ...lists.map(async list => {
      const others = (await readList(list, get)).filter(item => !isTrusted(item))
      if (others.length) where.push(`${others.length} in the list of ${list}`)
    }),
  ])
  if (!where.length) return null
  return `Refused: people outside .claude/trusted-people.json wrote part of this (${where.sort().join(', ')}). ` +
    'Read it without their text: node tools/hooks/read-thread.mjs <number>, or --list. Tell the user that it is there.'
}

async function main() {
  let text = ''
  for await (const chunk of process.stdin) text += chunk
  const { tool_name: tool, tool_input: input } = JSON.parse(text)
  const reads = findReads(tool, input)
  if (!reads.threads.length && !reads.lists.length) return
  let reason
  try { reason = await refusal(reads) } catch (error) {
    const detail = String(error.stderr || error.message).trim().split('\n').pop().slice(0, 200)
    reason = `Refused: could not look up who wrote this on GitHub (${detail}).`
  }
  if (!reason) return
  console.error(reason)
  process.exitCode = 2
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  // any other exit code would let the read through
  await main().catch(error => { console.error(`Refused: trust-guard failed (${error.message}).`); process.exitCode = 2 })
}
