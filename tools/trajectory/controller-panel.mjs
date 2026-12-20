const KIND_NAMES = { lc: 'Launch Control', launchkey: 'Launchkey', launchpad: 'Launchpad' }
const RIG_KEY = 'ce.controller-rig.drums'

export const controllerRows = devices => devices.map(device => {
  const { name, input, id, kind, mode, modeName, via, note, active, role, canAssignDrums, drumBank } = device
  const label = input ? `${name} · ${input} · ${id}` : name
  const detail = [mode && ['mode ' + mode, modeName].filter(Boolean).join(' · '),
    via === 'custom' ? 'custom mode' : '', note].filter(Boolean).join(' · ')
  const title = name || KIND_NAMES[kind] || 'MIDI device'
  return { id, label: label || title, detail, active: active === true, role, canAssignDrums, drumBank }
})

export const paintControllers = (container, devices, running, rig = {}) => {
  const rows = controllerRows(devices)
  const { ownerDocument: doc } = container
  const focused = doc.activeElement?.dataset.controllerRole
  if (!rows.length) {
    container.textContent = running ? 'No controller found. Mouse controls available.' : ''
    return
  }
  container.replaceChildren(...rows.map(({ id, label, detail, active, role, canAssignDrums, drumBank }) => {
    const row = doc.createElement('div')
    if (id != null) row.dataset.controllerId = id
    const name = doc.createElement(active ? 'strong' : 'span')
    name.textContent = label
    row.append(name, [role !== 'drums' && detail, active && 'last moved'].filter(Boolean).map(text => ' · ' + text).join(''))
    if (canAssignDrums && id != null) {
      const field = doc.createElement('select')
      field.dataset.controllerRole = id
      field.setAttribute('aria-label', label + ' role')
      for (const [value, text] of [['main', 'Main'], ['drums', 'Drums']]) {
        const option = doc.createElement('option')
        option.value = value
        option.textContent = text
        field.append(option)
      }
      field.value = rig.drums === id ? 'drums' : 'main'
      field.disabled = Boolean(rig.pending)
      field.addEventListener('change', () => rig.choose(field.value === 'drums' ? id : ''))
      row.append(' ', field)
      if (drumBank?.length) {
        const bank = doc.createElement('div')
        bank.textContent = drumBank.filter(Boolean).join(' · ')
        row.append(bank)
      } else if (rig.drums === id && role !== 'drums') {
        const status = doc.createElement('div')
        status.textContent = 'Main while only one LC is available'
        row.append(status)
      }
    }
    return row
  }))
  if (rig.drums && rows.some(row => row.canAssignDrums) && rows.every(row => row.id !== rig.drums)) {
    const status = doc.createElement('div')
    status.textContent = 'Saved Drums input disconnected'
    container.append(status)
  }
  if (focused && !rig.pending) {
    // Device updates can arrive while a choice is in focus.
    for (const field of container.querySelectorAll('[data-controller-role]')) {
      if (field.dataset.controllerRole === focused) field.focus()
    }
  }
}

export const mountControllerRig = (status, redraw, { storage = globalThis.localStorage, request = globalThis.fetch } = {}) => {
  const rig = {
    drums: '',
    pending: false,
    async choose(id, restore = false) {
      if (rig.pending || (!restore && id === rig.drums)) return
      rig.pending = true
      status.textContent = ''
      if (!restore) redraw()
      try {
        const response = await request('sc/controller-rig', {
          method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ drums: id })
        })
        if (!response.ok) throw new Error('Could not apply the controller setup')
        rig.drums = id
        try { storage.setItem(RIG_KEY, id) } catch { status.textContent = 'Controller setup is active for this session.' }
      } catch {
        status.textContent = 'Could not apply the controller setup.'
      } finally {
        rig.pending = false
        redraw()
      }
    }
  }
  try { rig.drums = storage.getItem(RIG_KEY) ?? '' } catch {}
  if (rig.drums) void rig.choose(rig.drums, true)
  return rig
}
