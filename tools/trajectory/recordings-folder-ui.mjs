// The Recordings section of Settings: the folder Record writes into (recordings-folder.mjs keeps it on the server).
// Save takes the typed folder, an empty field means the default; the next recording goes there.
const ROUTE = '/settings/recordings-folder'

export const mountRecordingsFolder = container => {
  const label = document.createElement('label')
  const name = Object.assign(document.createElement('span'), { textContent: 'Folder' })
  const input = Object.assign(document.createElement('input'), { type: 'text', spellcheck: false, size: 48 })
  const save = Object.assign(document.createElement('button'), { type: 'button', textContent: 'Save' })
  const status = Object.assign(document.createElement('output'), { textContent: '' })
  label.title = 'Where Record writes the WAVs, one folder per track'
  label.append(name, input, save, status)
  container.replaceChildren(label)

  const show = ({ folder, default: fallback, fromEnv }) => {
    input.value = folder
    input.placeholder = fallback
    input.disabled = save.disabled = fromEnv
    status.textContent = fromEnv ? 'Set by RECORDINGS_DIR' : ''
  }
  const refresh = async () => {
    try {
      const response = await fetch(ROUTE, { cache: 'no-store' })
      if (!response.ok) throw new Error(await response.text())
      show(await response.json())
    } catch (error) {
      status.textContent = error.message
    }
  }
  save.onclick = async () => {
    status.textContent = 'Saving …'
    try {
      const response = await fetch(ROUTE, { method: 'PUT', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ folder: input.value }) })
      if (!response.ok) throw new Error(await response.text())
      show(await response.json())
      status.textContent = 'Saved'
    } catch (error) {
      status.textContent = error.message
    }
  }
  input.onkeydown = event => { if (event.key === 'Enter') save.click() }
  refresh()
  return { refresh }
}
