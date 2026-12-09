import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { DEFAULT_FOLDER, recordingsFolder, setRecordingsFolder } from './recordings-folder.mjs'

const scratch = fs.mkdtempSync(path.join(os.tmpdir(), 'recordings-folder-'))
const configFile = path.join(scratch, 'config', 'config.json')
const saved = { config: process.env.CE_CONFIG_FILE, recordings: process.env.RECORDINGS_DIR }
process.env.CE_CONFIG_FILE = configFile
delete process.env.RECORDINGS_DIR
test.after(() => {
  for (const [key, value] of [['CE_CONFIG_FILE', saved.config], ['RECORDINGS_DIR', saved.recordings]]) {
    if (value === undefined) delete process.env[key]
    else process.env[key] = value
  }
  fs.rmSync(scratch, { recursive: true, force: true })
})

test('recordings folder: the default without a config file', () => {
  assert.equal(recordingsFolder(), DEFAULT_FOLDER)
  assert.equal(DEFAULT_FOLDER, path.join(os.homedir(), 'Documents', 'cerulean-echoes', 'recordings'))
})

test('recordings folder: a saved folder is created, kept in the config file and used', () => {
  const folder = path.join(scratch, 'takes', 'audio')
  assert.equal(setRecordingsFolder(folder), folder)
  assert.ok(fs.statSync(folder).isDirectory())
  assert.equal(JSON.parse(fs.readFileSync(configFile, 'utf8')).recordingsFolder, folder)
  assert.equal(recordingsFolder(), folder)
})

test('recordings folder: other config keys stay, an empty folder goes back to the default', () => {
  fs.writeFileSync(configFile, JSON.stringify({ other: 1, recordingsFolder: scratch }))
  assert.equal(setRecordingsFolder('  '), DEFAULT_FOLDER)
  assert.deepEqual(JSON.parse(fs.readFileSync(configFile, 'utf8')), { other: 1 })
  assert.equal(recordingsFolder(), DEFAULT_FOLDER)
})

test('recordings folder: a relative path is refused, ~ is the home folder', () => {
  assert.throws(() => setRecordingsFolder('recordings'), /full path/)
  setRecordingsFolder(scratch)
  const home = fs.mkdtempSync(path.join(os.homedir(), '.ce-recordings-test-'))
  try {
    assert.equal(setRecordingsFolder('~/' + path.basename(home)), home)
  } finally {
    fs.rmSync(home, { recursive: true, force: true })
  }
})

test('recordings folder: RECORDINGS_DIR wins over the config file', () => {
  setRecordingsFolder(scratch)
  process.env.RECORDINGS_DIR = path.join(scratch, 'env')
  try {
    assert.equal(recordingsFolder(), path.join(scratch, 'env'))
  } finally {
    delete process.env.RECORDINGS_DIR
  }
})
