const KIND_NAMES = { lc: 'Launch Control', launchkey: 'Launchkey', launchpad: 'Launchpad' }

export const controllerRows = devices => devices.map(device => {
  const { name, input, id, kind, mode, modeName, via, note, active } = device
  const label = input ? `${name} · ${input} · ${id}` : name
  const detail = [mode && ['mode ' + mode, modeName].filter(Boolean).join(' · '),
    via === 'custom' ? 'custom mode' : '', note].filter(Boolean).join(' · ')
  const title = name || KIND_NAMES[kind] || 'MIDI device'
  return { id, label: label || title, detail, active: active === true }
})

export const paintControllers = (container, devices, running) => {
  const rows = controllerRows(devices)
  if (!rows.length) {
    container.textContent = running ? 'No controller found. Mouse controls available.' : ''
    return
  }
  container.replaceChildren(...rows.map(({ id, label, detail, active }) => {
    const row = container.ownerDocument.createElement('div')
    if (id != null) row.dataset.controllerId = id
    const name = container.ownerDocument.createElement(active ? 'strong' : 'span')
    name.textContent = label
    row.append(name, [detail, active && 'last moved'].filter(Boolean).map(text => ' · ' + text).join(''))
    return row
  }))
}
