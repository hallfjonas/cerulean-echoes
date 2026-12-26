// Reads an issue or pull request of this repo and shows only what trusted people wrote (.claude/trusted-people.json).
// Usage: node tools/hooks/read-thread.mjs <number> | --list [--all]   (--list: open issues and pull requests)
import { isTrusted, readList, readThread } from './github-trust.mjs'

const args = process.argv.slice(2)
const number = Number(args.find(arg => /^\d+$/.test(arg)))
const hidden = count => { if (count) console.log(`\n[${count} left out: not written by a trusted person]`) }

if (args.includes('--list')) {
  const threads = (await readList('threads')).filter(({ state }) => args.includes('--all') || state === 'open')
  for (const thread of threads.filter(isTrusted)) {
    console.log(`#${thread.number} ${thread.pull_request ? 'PR' : 'issue'} ${thread.state} ${thread.user.login}: ${thread.title}`)
  }
  hidden(threads.filter(thread => !isTrusted(thread)).length)
} else if (number) {
  const { issue, comments, reviews, reviewComments } = await readThread(number)
  if (isTrusted(issue)) console.log(`#${number} ${issue.title}\n${issue.state}, by ${issue.user.login}\n\n${issue.body ?? ''}`)
  const replies = [...comments, ...reviews, ...reviewComments]
  const when = item => item.created_at ?? item.submitted_at ?? ''
  for (const item of replies.filter(isTrusted).sort((a, b) => when(a).localeCompare(when(b)))) {
    if (!item.body && !item.state) continue
    const place = [item.state, item.path && `${item.path}:${item.line ?? item.original_line ?? ''}`].filter(Boolean).join(' ')
    console.log(`\n--- ${item.user.login} ${when(item)} ${place}\n${item.body ?? ''}`)
  }
  hidden([issue, ...replies].filter(item => !isTrusted(item)).length)
} else {
  console.error('usage: node tools/hooks/read-thread.mjs <number> | --list [--all]')
  process.exitCode = 1
}
