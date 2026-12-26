// Who wrote what on this repo's GitHub page, split into trusted people (.claude/trusted-people.json) and everyone else.
// Used by trust-guard.mjs (refuses a read that would show other people's text) and read-thread.mjs (shows the rest).
import { execFile } from 'child_process'
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'
import { promisify } from 'util'

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
export const { repo, people } = JSON.parse(fs.readFileSync(path.join(repoRoot, '.claude', 'trusted-people.json'), 'utf8'))
const trusted = new Set(people.map(name => name.toLowerCase()))
// a deleted account has no user: not trusted
export const isTrusted = item => trusted.has(item.user?.login?.toLowerCase())

const PAGE = 100
const run = promisify(execFile)
const ghGet = async route =>
  JSON.parse((await run('gh', ['api', '-X', 'GET', route], { maxBuffer: 1 << 28, timeout: 20000 })).stdout)

// every page of a list (gh's --paginate can stop early behind a proxy)
export async function getAll(route, get = ghGet) {
  const items = []
  for (let page = 1; ; page++) {
    const batch = await get(`${route}${route.includes('?') ? '&' : '?'}per_page=${PAGE}&page=${page}`)
    items.push(...batch)
    if (batch.length < PAGE) return items
  }
}

// one issue or pull request with everything written in it
export async function readThread(number, get = ghGet) {
  const base = `repos/${repo}`
  const issue = await get(`${base}/issues/${number}`)
  const [comments, reviews, reviewComments] = await Promise.all([
    getAll(`${base}/issues/${number}/comments`, get),
    issue.pull_request ? getAll(`${base}/pulls/${number}/reviews`, get) : [],
    issue.pull_request ? getAll(`${base}/pulls/${number}/comments`, get) : [],
  ])
  return { issue, comments, reviews, reviewComments }
}

export const LISTS = {
  threads: 'issues?state=all',        // titles and descriptions of issues and pull requests
  comments: 'issues/comments',
  reviewComments: 'pulls/comments',
  commitComments: 'comments',
}
export const readList = (name, get = ghGet) => getAll(`repos/${repo}/${LISTS[name]}`, get)
