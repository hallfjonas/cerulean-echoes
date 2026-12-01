// Test reporter for `npm test` (beside the spec reporter): how long the run and each test file took, slowest first,
// with the total of the previous run of the same files for comparison. Every run is appended to
// tools/.test-durations.jsonl (not in git); in GitHub Actions the table also goes to the job summary.
// Files run one at a time (--test-concurrency=1), so a file's time is the wall time since the previous file finished.
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const tools = path.dirname(fileURLToPath(import.meta.url))
const HISTORY = path.join(tools, '.test-durations.jsonl')

const format = ms => {
  if (ms < 10e3) return `${(ms / 1000).toFixed(1)}s`
  const seconds = Math.round(ms / 1000)
  return seconds < 60 ? `${seconds}s` : `${Math.floor(seconds / 60)}m${String(seconds % 60).padStart(2, '0')}s`
}

const sameFiles = (a, b) => Object.keys(a).sort().join() === Object.keys(b).sort().join()
const previousTotal = files => {
  try {
    const runs = fs.readFileSync(HISTORY, 'utf8').trim().split('\n').map(line => JSON.parse(line))
    return runs.findLast(run => sameFiles(run.files, files))?.totalMs
  } catch {
    return null
  }
}

export default async function * durations(source) {
  const started = Date.now()
  let last = started
  const files = {}
  let counts = null
  for await (const event of source) {
    if (event.type !== 'test:summary') continue
    if (event.data.file) {
      const now = Date.now()
      files[path.relative(tools, event.data.file)] = now - last
      last = now
    } else {
      counts = event.data.counts
    }
  }
  const totalMs = Date.now() - started
  const previous = previousTotal(files)
  const slowest = Object.entries(files).sort((a, b) => b[1] - a[1])
  yield `\ntest durations: total ${format(totalMs)}` + (previous ? ` (previous run ${format(previous)})` : '') +
    `, ${slowest.length} files\n`
  for (const [file, ms] of slowest) yield `  ${format(ms).padStart(6)}  ${file}\n`
  if (process.env.GITHUB_STEP_SUMMARY) {
    fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,
      `### Test durations: ${format(totalMs)}\n\n| time | file |\n|---:|---|\n` +
      slowest.map(([file, ms]) => `| ${format(ms)} | ${file} |`).join('\n') + '\n')
  }
  fs.appendFileSync(HISTORY, JSON.stringify({ at: new Date(started).toISOString(), totalMs, passed: counts?.passed,
    failed: counts?.failed, files }) + '\n')
}
