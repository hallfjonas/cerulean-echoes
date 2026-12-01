// Which player this is: version (tools/package.json), git branch and commit of the folder it runs from, its folder,
// pid and port. Read once when the server starts (GET /identity); a second server on a taken port reads the running
// one's identity to say which player holds the port.
import fs from 'fs'
import path from 'path'
import { execFileSync } from 'child_process'
import { fileURLToPath } from 'url'

const tools = path.join(path.dirname(fileURLToPath(import.meta.url)), '..')

const git = (repo, ...args) => {
  try {
    return execFileSync('git', ['-C', repo, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim()
  } catch {
    return null
  }
}

export const readIdentity = ({ repo, port }) => ({
  app: 'cerulean-echoes',
  version: JSON.parse(fs.readFileSync(path.join(tools, 'package.json'), 'utf8')).version ?? null,
  branch: git(repo, 'rev-parse', '--abbrev-ref', 'HEAD'),
  commit: git(repo, 'rev-parse', '--short', 'HEAD'),
  dirty: git(repo, 'status', '--porcelain', '--untracked-files=no') ? true : false,
  repo,
  port,
  pid: process.pid,
  startedAt: new Date().toISOString(),
})

export const identityLabel = identity => [identity.version && 'v' + identity.version, identity.branch,
  identity.commit && identity.commit + (identity.dirty ? '+' : '')].filter(Boolean).join(' · ')

export const runningIdentity = async port => {
  try {
    const response = await fetch(`http://127.0.0.1:${port}/identity`, { signal: AbortSignal.timeout(2000) })
    const identity = await response.json()
    return identity?.app === 'cerulean-echoes' ? identity : null
  } catch {
    return null
  }
}
