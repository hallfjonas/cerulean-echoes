// The audience mic: an input (a room mic, the laptop's mic, an interface) whose sound goes into every recording with
// the master: the crowd, the cheers, the room. It reaches the output only with Mon. Two places, which always agree
// (both follow SC's host state):
// - the Audience mic section of Settings (mountAudienceMic): the mic and its level;
// - the mic panel of the Live sidebar (mountMicPanel), opened by the mic button: the mic, its level, Mute and Solo (the
//   recording only: Mute = no mic in it, Solo = only the mic), Mon (the mic to the output too, at its level; off by
//   default: on speakers it can howl; SC's feedback guard notches each howl out and switches Mon off only when it
//   cannot, the panel says which) and the meter. The button is lit while a mic is chosen.
// The inputs come from SC (engine.inputs, which starts SC), a change restarts SC's sound server with the input
// (engine.setMic, sc-link.mjs) and is only possible while no track plays; level, mute, solo and monitor act at once,
// also during a recording (engine.setMicGain, engine.setMicMix). The meter shows the mic's peak after its level, 10
// times a second, while a mic is on.
import { MIC_GAIN_RANGE, MIC_GAIN_DEFAULT } from './mic-gain.mjs'

export const micOptions = ({ current, inputs }) => {
  const names = inputs.includes(current) || !current ? inputs : [current, ...inputs]
  return [{ value: '', label: 'Off' }, ...names.map(name => ({ value: name, label: name }))]
}

// the mic list and its switch, for Settings and the sidebar; refresh() reads the inputs again (inputs come and go)
const micChooser = (engine, onChange = () => {}) => {
  const select = document.createElement('select')
  const status = document.createElement('output')
  let busy = false
  const refresh = async () => {
    if (busy || document.activeElement === select) return
    try {
      if (!engine.host().ready) status.textContent = 'Starting the sound …'
      const result = await engine.inputs()
      select.replaceChildren(...micOptions(result).map(({ value, label }) => new Option(label, value)))
      select.value = result.current
      const playing = Boolean(engine.host().track)
      select.disabled = playing
      status.textContent = playing ? 'Stop the track to change the mic' : ''
      onChange(result.current)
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
  return { select, status, refresh }
}

export const mountAudienceMic = (container, engine) => {
  const row = (text, title, ...parts) => {
    const label = document.createElement('label')
    label.title = title
    label.append(Object.assign(document.createElement('span'), { textContent: text }), ...parts)
    return label
  }
  const gain = Object.assign(document.createElement('input'), { type: 'range', min: MIC_GAIN_RANGE[0],
    max: MIC_GAIN_RANGE[1], step: 1, value: MIC_GAIN_DEFAULT })
  const gainText = document.createElement('output')
  const meter = Object.assign(document.createElement('meter'),
    { min: 0, max: 1, low: 0.5, high: 0.9, optimum: 0.3, value: 0 })
  let events = null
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
  const showGain = db => { gain.value = db; gainText.textContent = `${db > 0 ? '+' : ''}${db} dB` }
  const chooser = micChooser(engine, current => {
    if (document.activeElement !== gain) showGain(engine.host().micGain ?? MIC_GAIN_DEFAULT)
    gain.disabled = !current
    listen(Boolean(current) && container.offsetParent !== null)
  })
  const { select, status, refresh } = chooser
  container.replaceChildren(
    row('Mic', 'The input that records the room: into recordings; to the output only with Mon', select, status),
    row('Level', 'The mic in the recording, against the music; the meter shows it after this level',
      gain, gainText, meter))

  gain.oninput = () => {
    showGain(Number(gain.value))
    engine.setMicGain(Number(gain.value)).catch(error => { status.textContent = error.message })
  }
  // inputs come and go (an interface over USB): the list is read again every few seconds while Settings is open;
  // the meter listens only then
  setInterval(() => {
    if (container.offsetParent === null) return listen(false)
    if (document.activeElement !== gain) refresh()
  }, 3000)
  return { refresh }
}

const OPEN_KEY = 'ce.micPanel'

export const howlText = ({ freq, notches, off }) => {
  const at = freq >= 1000 ? `${(freq / 1000).toFixed(1)} kHz` : `${freq} Hz`
  return off ? `Feedback at ${at} would not stop: Mon switched off. Turn down or use headphones.`
    : `Feedback at ${at} notched out (${notches} of 6 notches in use)`
}

export const mountMicPanel = (container, toggle, engine) => {
  const chooser = micChooser(engine)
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
  const levelRow = Object.assign(document.createElement('div'), { className: 'row' })
  levelRow.append(Object.assign(document.createElement('span'), { textContent: 'Level' }), gainText)
  const warning = Object.assign(document.createElement('output'), { className: 'mic-warning' })
  const mix = document.createElement('div')
  mix.append(levelRow, gain, toggles, meter, warning)
  container.replaceChildren(chooser.select, chooser.status, mix)
  let host = {}
  let open = false
  try { open = localStorage.getItem(OPEN_KEY) === '1' } catch {}

  const show = () => {
    container.hidden = !open
    toggle.setAttribute('aria-expanded', String(open))
    toggle.classList.toggle('mic-on', Boolean(host.mic))
    mix.hidden = !host.mic
    if (document.activeElement !== gain) gain.value = host.micGain ?? MIC_GAIN_DEFAULT
    const db = Number(gain.value)
    gainText.textContent = `${db > 0 ? '+' : ''}${db} dB`
    mute.setAttribute('aria-pressed', String(Boolean(host.micMute)))
    solo.setAttribute('aria-pressed', String(Boolean(host.micSolo)))
    monitor.setAttribute('aria-pressed', String(Boolean(host.micMonitor)))
    if (!host.mic) meter.value = 0
  }
  const setMix = changes => {
    host = { ...host, ...changes }
    show()
    engine.setMicMix({ mute: Boolean(host.micMute), solo: Boolean(host.micSolo), monitor: Boolean(host.micMonitor) })
      .catch(() => {})
  }
  mute.onclick = () => setMix({ micMute: !host.micMute })
  solo.onclick = () => setMix({ micSolo: !host.micSolo })
  monitor.onclick = () => {
    warning.textContent = ''
    setMix({ micMonitor: !host.micMonitor })
  }
  gain.oninput = () => {
    host = { ...host, micGain: Number(gain.value) }
    show()
    engine.setMicGain(Number(gain.value)).catch(() => {})
  }
  toggle.onclick = () => {
    open = !open
    try { localStorage.setItem(OPEN_KEY, open ? '1' : '0') } catch {}
    show()
    if (open) chooser.refresh()
  }
  const events = new EventSource('sc/events')
  events.onmessage = event => {
    const { type, data } = JSON.parse(event.data)
    if (type === 'host') {
      const changed = data.mic !== host.mic || data.track !== host.track || data.ready !== host.ready
      host = data
      show()
      if (open && changed && host.ready) chooser.refresh()
    } else if (type === 'miclevel') meter.value = data
    else if (type === 'michowl') warning.textContent = howlText(data)
  }
  // the list is read again every few seconds while the panel is open and SC runs (opening the panel starts SC)
  setInterval(() => { if (open && host.ready && container.offsetParent !== null) chooser.refresh() }, 3000)
  show()
}
