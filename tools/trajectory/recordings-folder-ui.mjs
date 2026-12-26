// The Recordings section of Settings: the folder Record writes into (recordings-folder.mjs keeps it on the server).
// Choose opens the system folder dialog; the next recording goes to the chosen folder.
const ROUTE = '/settings/recordings-folder'

export const mountRecordingsFolder = container => {
  const label = document.createElement('label')
  const name = Object.assign(document.createElement('span'), { textContent: 'Folder' })
  const path = document.createElement('code')
  label.style.textTransform = 'none'
  const choose = Object.assign(document.createElement('button'), { type: 'button', textContent: 'Choose …' })
  const status = Object.assign(document.createElement('output'), { textContent: '' })
  label.title = 'Where Record writes the WAVs, one folder per track'
  label.append(name, path, choose, status)
  container.replaceChildren(label)

  const show = ({ folder, fromEnv }) => {
    path.textContent = folder
    choose.disabled = fromEnv
    status.textContent = fromEnv ? 'Set by RECORDINGS_DIR' : ''
  }
  const request = async (route, options, done) => {
    status.textContent = '…'
    try {
      const response = await fetch(route, { cache: 'no-store', ...options })
      if (!response.ok) throw new Error(await response.text())
      const state = await response.json()
      show(state)
      if (done) status.textContent = state.cancelled ? '' : done
    } catch (error) {
      status.textContent = error.message
    }
  }
  const refresh = () => request(ROUTE)
  choose.onclick = () => request(`${ROUTE}/pick`, { method: 'POST' }, 'Saved')
  refresh()
  return { refresh }
}
