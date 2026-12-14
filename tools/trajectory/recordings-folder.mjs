// The recordings folder: where Record writes its WAVs and sidecars (recording.mjs), one folder for every checkout of
// the repo. Chosen in Settings (Recordings), kept in the user's config file (~/Library/Application Support/
// cerulean-echoes/config.json, or CE_CONFIG_FILE) as recordingsFolder; the default is ~/Documents/cerulean-echoes/
// recordings. RECORDINGS_DIR wins over both (tests and checks record into a temporary folder).
//   GET /settings/recordings-folder   → { folder, default, fromEnv }
//   PUT /settings/recordings-folder   body { folder } (absolute or ~/…; empty = the default) → the same as GET
//   POST /settings/recordings-folder/pick   opens the macOS folder dialog on this Mac and saves the chosen folder
//                                      → the same as GET; { cancelled: true } plus the same when the dialog is closed
// A new folder applies to the next recording; one that records keeps its file.
import fs from 'fs'
import { execFile } from 'child_process'
import os from 'os'
import path from 'path'

export const DEFAULT_FOLDER = path.join(os.homedir(), 'Documents', 'cerulean-echoes', 'recordings')

const configFile = () => process.env.CE_CONFIG_FILE ??
  path.join(os.homedir(), 'Library', 'Application Support', 'cerulean-echoes', 'config.json')

const readConfig = () => {
  try {
    return JSON.parse(fs.readFileSync(configFile(), 'utf8'))
  } catch {
    return {}
  }
}

const expand = folder => folder === '~' || folder.startsWith('~/') ? path.join(os.homedir(), folder.slice(1)) : folder

export const recordingsFolder = () => process.env.RECORDINGS_DIR ?? readConfig().recordingsFolder ?? DEFAULT_FOLDER

export const setRecordingsFolder = input => {
  const wanted = expand(String(input ?? '').trim())
  if (wanted && !path.isAbsolute(wanted)) {
    throw Object.assign(new Error('the folder must be a full path'), { status: 400 })
  }
  const folder = wanted ? path.resolve(wanted) : DEFAULT_FOLDER
  try {
    fs.mkdirSync(folder, { recursive: true })
    fs.accessSync(folder, fs.constants.W_OK)
  } catch {
    throw Object.assign(new Error(`cannot write to ${folder}`), { status: 400 })
  }
  const config = readConfig()
  if (folder === DEFAULT_FOLDER) delete config.recordingsFolder
  else config.recordingsFolder = folder
  fs.mkdirSync(path.dirname(configFile()), { recursive: true })
  fs.writeFileSync(configFile(), JSON.stringify(config, null, 2) + '\n')
  return folder
}

const state = () => ({ folder: recordingsFolder(), default: DEFAULT_FOLDER,
  fromEnv: Boolean(process.env.RECORDINGS_DIR) })

const readJson = request => new Promise((resolve, reject) => {
  let text = ''
  request.on('data', chunk => { text += chunk; if (text.length > 64 * 1024) request.destroy() })
  request.on('end', () => {
    try { resolve(JSON.parse(text || '{}')) } catch { reject(Object.assign(new Error('bad JSON'), { status: 400 })) }
  })
  request.on('error', reject)
})

const appleScriptText = text => text.replace(/[\\"]/g, '\\$&')

export const pickFolder = (start = recordingsFolder(), run = execFile) => new Promise(resolve => {
  const location = fs.existsSync(start) ? start : os.homedir()
  const script = `POSIX path of (choose folder with prompt "Recordings folder" ` +
    `default location (POSIX file "${appleScriptText(location)}"))`
  run('osascript', ['-e', script], (error, stdout) => {
    resolve(error ? null : stdout.trim().replace(/(.)\/$/, '$1'))
  })
})

export const handleRecordingsFolder = (request, response, fromOwnPage) => {
  if (!fromOwnPage(request)) return response.writeHead(403).end('forbidden')
  const answer = json => response.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' })
    .end(JSON.stringify(json))
  if (request.url.split('?')[0].endsWith('/pick')) {
    if (request.method !== 'POST') return response.writeHead(405).end('POST')
    return pickFolder().then(folder => {
      if (folder) setRecordingsFolder(folder)
      answer({ ...state(), cancelled: !folder })
    }).catch(error => response.writeHead(error.status ?? 500).end(error.message))
  }
  if (request.method === 'GET') return answer(state())
  if (request.method !== 'PUT') return response.writeHead(405).end('GET or PUT')
  readJson(request).then(body => {
    setRecordingsFolder(body.folder)
    answer(state())
  }).catch(error => response.writeHead(error.status ?? 500).end(error.message))
}
