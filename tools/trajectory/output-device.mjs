// The Sound output section of Settings: which audio output SuperCollider plays through. The outputs come from SC
// (engine.devices), so the list fills once SC runs (a track was started); a change restarts SC's sound server on the
// new output and plays the track again from bar 0 (engine.setDevice, sc-link.mjs).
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
    const current = engine.host().device ?? ''
    if (!engine.host().ready) {
      show([{ value: current, label: current || DEFAULT_LABEL }], current)
      select.disabled = true
      status.textContent = 'Start a track to list the outputs'
      return
    }
    try {
      const result = await engine.devices()
      show(outputOptions(result), result.current)
      select.disabled = false
      status.textContent = ''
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
  return { refresh }
}
