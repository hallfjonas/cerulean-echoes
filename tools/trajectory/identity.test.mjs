// GET /identity says which player runs (version, branch, folder, pid); a second server on the same port names it and
// ends with exit code 1 instead of a stack trace. No SuperCollider needed (SCLANG=none).
import { test } from 'node:test'
import assert from 'node:assert/strict'
import path from 'path'
import { spawn } from 'child_process'
import { fileURLToPath } from 'url'

const here = path.dirname(fileURLToPath(import.meta.url))
const PORT = 8794
const env = { ...process.env, CE_SC_PORT: '57165', CE_SC_SERVER_PORT: '57166', SCLANG: 'none' }

const until = async (check, ms = 10e3) => {
  for (const end = Date.now() + ms; Date.now() < end; await new Promise(resolve => setTimeout(resolve, 100))) {
    const hit = await check().catch(() => null)
    if (hit) return hit
  }
  throw new Error('timed out')
}

test('identity: the running player names itself, a second one on its port says so and exits', { timeout: 30e3 },
  async () => {
  const first = spawn(process.execPath, [path.join(here, 'server.mjs'), String(PORT)], { env, stdio: 'ignore' })
  try {
    const identity = await until(() => fetch(`http://localhost:${PORT}/identity`).then(r => r.json()))
    assert.equal(identity.app, 'cerulean-echoes')
    assert.match(identity.version, /^\d+\.\d+\.\d+$/)
    assert.equal(identity.pid, first.pid)
    assert.equal(identity.port, PORT)
    assert.ok(identity.repo && identity.commit && identity.branch)

    const second = spawn(process.execPath, [path.join(here, 'server.mjs'), String(PORT)],
      { env: { ...env, CE_SC_PORT: '57167', CE_SC_SERVER_PORT: '57168' }, stdio: ['ignore', 'ignore', 'pipe'] })
    let stderr = ''
    second.stderr.on('data', chunk => { stderr += chunk })
    const code = await new Promise(resolve => second.on('exit', resolve))
    assert.equal(code, 1)
    assert.match(stderr, new RegExp(`port ${PORT} is taken by player .*pid ${first.pid}`))
    assert.doesNotMatch(stderr, /EADDRINUSE|at Server/)
  } finally {
    first.kill('SIGINT')
    await new Promise(resolve => first.on('exit', resolve))
  }
})
