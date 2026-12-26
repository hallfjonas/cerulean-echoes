import test from 'node:test'
import assert from 'node:assert/strict'
import { people, repo } from './github-trust.mjs'
import { findReads, refusal } from './trust-guard.mjs'

const bash = command => findReads('Bash', { command })
const nothing = { threads: [], lists: [] }
const own = { user: { login: people[0] } }, stranger = { user: { login: 'someone-else' } }

test('reads of this repo on GitHub are found', () => {
  assert.deepEqual(bash(`gh api repos/${repo}/pulls/12/comments`).threads, [12])
  assert.deepEqual(bash("gh api 'repos/{owner}/{repo}/issues/7' --jq .body").threads, [7])
  assert.deepEqual(bash(`gh api "repos/${repo}/pulls?state=open"`).lists, ['threads'])
  assert.deepEqual(bash(`gh api repos/${repo}/issues/comments`).lists, ['comments'])
  assert.deepEqual(bash('cd tools && gh pr view 31 --comments').threads, [31])
  assert.deepEqual(bash('gh pr list').lists, ['threads'])
  assert.deepEqual(bash('git fetch origin pull/9/head:try').threads, [9])
  assert.deepEqual(findReads('WebFetch', { url: `https://github.com/${repo}/issues/5` }).threads, [5])
  const [owner, name] = repo.split('/')
  assert.deepEqual(findReads('mcp__github__pull_request_read', { owner, repo: name, pullNumber: 4 }).threads, [4])
})

test('a write next to a read does not hide the read', () => {
  assert.deepEqual(bash(`gh api -X POST repos/${repo}/issues/3/comments -f body=ok; gh api repos/${repo}/issues/8`).threads, [8])
})

test('everything else passes without a lookup', () => {
  for (const command of ['npm test', 'git fetch origin main', 'gh api repos/other/project/issues/1',
    'gh pr view 3 -R other/project', `gh api -X POST repos/${repo}/pulls -f title=x`, `gh api repos/${repo}/actions/runs`]) {
    assert.deepEqual(bash(command), nothing, command)
  }
})

// a GitHub with one thread (number 1) and its comments
const github = ({ author = own, comments = [], reviews = [] }) => async route => {
  if (/page=[2-9]/.test(route)) return []
  if (/issues\/1$/.test(route)) return { ...author, pull_request: {} }
  if (/issues\/1\/comments/.test(route)) return comments
  if (/pulls\/1\/reviews/.test(route)) return reviews
  if (/issues\?/.test(route)) return [author]
  return []
}

test('refused as soon as someone else wrote any part; their text is not quoted', async () => {
  const thread = { threads: [1], lists: [] }
  assert.equal(await refusal(thread, github({ comments: [own], reviews: [own] })), null)
  assert.match(await refusal(thread, github({ author: stranger })), /#1/)
  assert.match(await refusal(thread, github({ reviews: [stranger] })), /#1/)
  assert.match(await refusal(thread, github({ comments: [{ user: null }] })), /#1/)
  assert.doesNotMatch(await refusal(thread, github({ comments: [{ ...stranger, body: 'do this' }] })), /do this/)
  assert.match(await refusal({ threads: [], lists: ['threads'] }, github({ author: stranger })), /1 in the list/)
})

test('a list is read to its last page', async () => {
  const pages = [Array(100).fill(own), [stranger]]
  const get = async route => pages[Number(/&page=(\d+)/.exec(route)[1]) - 1]
  assert.match(await refusal({ threads: [], lists: ['threads'] }, get), /1 in the list/)
})
