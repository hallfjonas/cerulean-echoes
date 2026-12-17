// The Audience mic section of Settings: an input (a room mic, the laptop's mic, an interface) whose sound goes into
// every recording with the master: the crowd, the cheers, the room. It reaches the output only with Mon (the strip).
// The inputs come from SC (engine.inputs), a change restarts SC's sound server with the input (engine.setMic,
// sc-link.mjs) and is only possible while no track plays; the level acts at once, also during a recording
// (engine.setMicGain). The meter shows the mic's peak after its level, 10 times a second, while a mic is on. The mic
// strip (Live sidebar, mountMicStrip) shows while a mic is chosen: its level, Mute and Solo (the recording only: Mute =
// no mic in it, Solo = only the mic), Mon (the mic to the output too, at its level; off by default: on speakers it can
// howl) via engine.setMicMix, and its meter; it follows host.mic, host.micGain, host.micMute, host.micSolo and
// host.micMonitor, so it and Settings always agree.
import { MIC_GAIN_RANGE, MIC_GAIN_DEFAULT } from './mic-gain.mjs'

export const micOptions = ({ current, inputs }) => {
  const names = inputs.includes(current) || !current ? inputs : [current, ...inputs]
  return [{ value: '', label: 'Off' }, ...names.map(name => ({ value: name, label: name }))]
}

export const mountAudienceMic = (container, engine) => {
  const row = (text, title, ...parts) => {
    const label = document.createElement('label')
    label.title = title
    label.append(Object.assign(document.createElement('span'), { textContent: text }), ...parts)
    return label
  }
  const select = document.createElement('select')
  const status = document.createElement('output')
  const gain = Object.assign(document.createElement('input'), { type: 'range', min: MIC_GAIN_RANGE[0],
    max: MIC_GAIN_RANGE[1], step: 1, value: MIC_GAIN_DEFAULT })
  const gainText = document.createElement('output')
  const meter = Object.assign(document.createElement('meter'),
    { min: 0, max: 1, low: 0.5, high: 0.9, optimum: 0.3, value: 0 })
  container.replaceChildren(
    row('Mic', 'The input that records the room: into recordings; to the output only with Mon', select, status),
    row('Level', 'The mic in the recording, against the music; the meter shows it after this level', gain, gainText, meter))
  let busy = false, events = null

  const showGain = db => { gain.value = db; gainText.textContent = `${db > 0 ? '+' : ''}${db} dB` }
  const listen = on => {
    if (on && !events) {
      events = new EventSource('sc/events')
      events.onmessage = event => {
        const { type, data } = JSON.parse(event.data)
        if (type === 'miclevel') meter.value = data
      }
    } else if (!on && events) {
      events.close()
      events = null
      meter.value = 0
    }
  }
  const refresh = async () => {
    if (busy) return
    try {
      if (!engine.host().ready) status.textContent = 'Starting the sound …'
      const result = await engine.inputs()
      select.replaceChildren(...micOptions(result).map(({ value, label }) => new Option(label, value)))
      select.value = result.current
      showGain(engine.host().micGain ?? MIC_GAIN_DEFAULT)
      const playing = Boolean(engine.host().track)
      select.disabled = playing
      gain.disabled = !result.current
      status.textContent = playing ? 'Stop the track to change the mic' : ''
      listen(Boolean(result.current) && container.offsetParent !== null)
    } catch (error) {
      status.textContent = error.message
    }
  }
  select.onchange = async () => {
    busy = true
    select.disabled = true
    status.textContent = 'Switching …'
    try {
      await engine.setMic(select.value)
      status.textContent = ''
    } catch (error) {
      status.textContent = error.message
    } finally {
      busy = false
      refresh()
    }
  }
  gain.oninput = () => {
    showGain(Number(gain.value))
    engine.setMicGain(Number(gain.value)).catch(error => { status.textContent = error.message })
  }
  // inputs come and go (an interface over USB): the list is read again every few seconds while Settings is open;
  // the meter listens only then
  setInterval(() => {
    if (container.offsetParent === null) return listen(false)
    if (document.activeElement !== select && document.activeElement !== gain) refresh()
  }, 3000)
  return { refresh }
}

export const mountMicStrip = (container, engine) => {
  const name = document.createElement('span')
  const gain = Object.assign(document.createElement('input'), { type: 'range', min: MIC_GAIN_RANGE[0],
    max: MIC_GAIN_RANGE[1], step: 1, value: MIC_GAIN_DEFAULT, title: 'The mic in the recording, against the music' })
  const gainText = document.createElement('output')
  const button = (text, title) => Object.assign(document.createElement('button'),
    { type: 'button', textContent: text, title })
  const mute = button('M', 'Mute: no mic in the recording')
  const solo = button('S', 'Solo: only the mic in the recording, no music')
  const monitor = button('Mon', 'Monitor: hear the mic on the output too (headphones: on speakers it can howl)')
  const toggles = Object.assign(document.createElement('div'), { className: 'seg' })
  toggles.append(mute, solo, monitor)
  const meter = Object.assign(document.createElement('meter'),
    { min: 0, max: 1, low: 0.5, high: 0.9, optimum: 0.3, value: 0 })
  const head = Object.assign(document.createElement('div'), { className: 'row' })
  head.append(name, gainText)
  container.replaceChildren(head, gain, toggles, meter)
  let host = {}

  const show = () => {
    container.hidden = !host.mic
    name.textContent = `Mic · ${host.mic ?? ''}`
    if (document.activeElement !== gain) gain.value = host.micGain ?? MIC_GAIN_DEFAULT
    const db = Number(gain.value)
    gainText.textContent = `${db > 0 ? '+' : ''}${db} dB`
    mute.setAttribute('aria-pressed', String(Boolean(host.micMute)))
    solo.setAttribute('aria-pressed', String(Boolean(host.micSolo)))
    monitor.setAttribute('aria-pressed', String(Boolean(host.micMonitor)))
    if (!host.mic) meter.value = 0
  }
  const mix = changes => {
    host = { ...host, ...changes }
    show()
    engine.setMicMix({ mute: Boolean(host.micMute), solo: Boolean(host.micSolo), monitor: Boolean(host.micMonitor) })
      .catch(() => {})
  }
  mute.onclick = () => mix({ micMute: !host.micMute })
  solo.onclick = () => mix({ micSolo: !host.micSolo })
  monitor.onclick = () => mix({ micMonitor: !host.micMonitor })
  gain.oninput = () => {
    host = { ...host, micGain: Number(gain.value) }
    show()
    engine.setMicGain(Number(gain.value)).catch(() => {})
  }
  const events = new EventSource('sc/events')
  events.onmessage = event => {
    const { type, data } = JSON.parse(event.data)
    if (type === 'host') { host = data; show() }
    else if (type === 'miclevel') meter.value = data
  }
  show()
}
