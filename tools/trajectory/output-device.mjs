// The Sound output section of Settings: which audio output SuperCollider plays through. The outputs come from SC
// (engine.devices; opening Settings starts SC), a change restarts SC's sound server on the new output
// (engine.setDevice, sc-link.mjs) and is only possible while no track plays.
const DEFAULT_LABEL = 'System default'

export const outputOptions = ({ current, outputs }) => {
  const names = outputs.includes(current) || !current ? outputs : [current, ...outputs]
  return [{ value: '', label: DEFAULT_LABEL }, ...names.map(name => ({ value: name, label: name }))]
}

export const mountOutputDevice = (container, engine) => {
  const label = document.createElement('label')
  const name = Object.assign(document.createElement('span'), { textContent: 'Output' })
  const select = document.createElement('select')
  const status = Object.assign(document.createElement('output'), { textContent: '' })
  label.title = 'The audio output the music plays through'
  label.append(name, select, status)
  container.replaceChildren(label)
  let busy = false

  const show = (options, current) => {
    select.replaceChildren(...options.map(({ value, label }) => new Option(label, value)))
    select.value = current
  }
  const refresh = async () => {
    if (busy) return
    try {
      if (!engine.host().ready) status.textContent = 'Starting the sound …'
      const result = await engine.devices()
      show(outputOptions(result), result.current)
      const playing = Boolean(engine.host().track)
      select.disabled = playing
      status.textContent = playing ? 'Stop the track to change the output' : ''
    } catch (error) {
      status.textContent = error.message
    }
  }
  select.onchange = async () => {
    const wanted = select.value
    busy = true
    select.disabled = true
    status.textContent = 'Switching …'
    try {
      await engine.setDevice(wanted)
      status.textContent = ''
    } catch (error) {
      status.textContent = error.message
    } finally {
      busy = false
      refresh()
    }
  }
  refresh()
  // outputs come and go (headphones, an iPad over USB): the list is read again every few seconds while Settings is
  // open, except while the list is in use
  setInterval(() => {
    if (container.offsetParent !== null && document.activeElement !== select) refresh()
  }, 3000)
  return { refresh }
}
