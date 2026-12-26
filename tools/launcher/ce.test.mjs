// Feature test of the ce command (ce.sh) on throwaway git repos; open, pgrep and osascript are stand-ins, so no app is
// opened or quit.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'child_process'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { fileURLToPath } from 'url'

const source = path.join(path.dirname(fileURLToPath(import.meta.url)), 'ce.sh')
const scratch = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'ce-test-')))
const at = (...parts) => path.join(scratch, ...parts)
const bin = at('home/.local/bin'), calls = at('calls'), running = at('running')
const env = { ...process.env, HOME: at('home'), PATH: `${bin}:${process.env.PATH}`, GIT_CONFIG_NOSYSTEM: '1',
  GIT_AUTHOR_NAME: 't', GIT_AUTHOR_EMAIL: 't@example.com', GIT_COMMITTER_NAME: 't', GIT_COMMITTER_EMAIL: 't@example.com' }
const git = (dir, ...args) => execFileSync('git', ['-C', at(dir), ...args], { env, encoding: 'utf8', stdio: 'pipe' }).trim()
const commit = (dir, text) => {
  fs.writeFileSync(at(dir, 'file'), text)
  git(dir, 'add', '-A')
  git(dir, 'commit', '-qm', text)
}
const ce = (...args) => {
  fs.rmSync(calls, { force: true })
  const result = spawnSync('ce', args, { env, cwd: scratch, encoding: 'utf8' })
  return { ...result, calls: fs.existsSync(calls) ? fs.readFileSync(calls, 'utf8').trim().split('\n') : [] }
}
const file = () => fs.readFileSync(at('my repo/file'), 'utf8')
const opened = `open -n ${at('my repo')}/Cerulean Echoes.app`

test.before(() => {
  fs.mkdirSync(bin, { recursive: true })
  const stub = (name, body) => fs.writeFileSync(path.join(bin, name), `#!/bin/bash\n${body}\n`, { mode: 0o755 })
  stub('open', `echo "open $*" >> '${calls}'`)
  stub('pgrep', `[ -e '${running}' ] && echo 4242`)
  stub('osascript', `echo quit >> '${calls}'; rm -f '${running}'`)
  fs.mkdirSync(at('origin/Cerulean Echoes.app'), { recursive: true })
  fs.writeFileSync(at('origin/Cerulean Echoes.app/x'), '')
  git('origin', 'init', '-q', '-b', 'main')
  commit('origin', 'without ce')
  git('origin', 'branch', 'old')
  fs.mkdirSync(at('origin/tools/launcher'), { recursive: true })
  fs.copyFileSync(source, at('origin/tools/launcher/ce.sh'))
  commit('origin', 'main 1')
  execFileSync('git', ['clone', '-q', at('origin'), at('my repo')], { env })
  const installed = spawnSync('/bin/bash', [at('my repo/tools/launcher/ce.sh'), '--install'], { env, encoding: 'utf8' })
  assert.equal(installed.status, 0, installed.stderr)
})
test.after(() => fs.rmSync(scratch, { recursive: true, force: true }))

test('no branch: the latest origin/main, then the app opens', () => {
  commit('origin', 'main 2')
  const result = ce()
  assert.equal(result.status, 0, result.stderr)
  assert.equal(file(), 'main 2')
  assert.deepEqual(result.calls, [opened])
})

test('a branch: checked out and pulled; ce still works on one without ce.sh; a running app is quit first', () => {
  assert.equal(ce('old').status, 0)
  assert.equal(file(), 'without ce')
  git('origin', 'checkout', '-q', 'old')
  commit('origin', 'old 2')
  fs.writeFileSync(running, '')
  const result = ce('old')
  assert.equal(result.status, 0, result.stderr)
  assert.equal(file(), 'old 2')
  assert.deepEqual(result.calls, ['quit', opened])
})

test('a branch that is only local opens without a pull', () => {
  git('my repo', 'checkout', '-q', '--no-track', '-b', 'local')
  assert.deepEqual(ce('local').calls, [opened])
})

test('an unknown branch: git says so, the running app plays on', () => {
  fs.writeFileSync(running, '')
  const result = ce('nope')
  assert.notEqual(result.status, 0)
  assert.deepEqual(result.calls, [])
  fs.rmSync(running)
})
