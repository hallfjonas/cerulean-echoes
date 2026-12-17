// The audience mic: an input (a room mic, the laptop's mic, an interface) recorded into its own file next to the music:
// <name>.mic.wav beside <name>.wav, equally long (the crowd, the cheers, the room). It is never played. Two places,
// which always agree (both follow SC's host state):
// - the Audience mic section of Settings (mountAudienceMic): the mic and its level;
// - the mic panel of the Live sidebar (mountMicPanel), opened by the mic button (lit while a mic is chosen): the mic,
//   its level, and the recording levels: Music (the master, what <name>.wav gets) and Mic (what <name>.mic.wav gets),
//   each with its peak in dB and a mark when it reaches full scale (Music: clips; Mic: the limiter at -1 dBFS acts).
// The inputs come from SC (engine.inputs, which starts SC), a change restarts SC's sound server with the input
// (engine.setMic, sc-link.mjs) and is only possible while no track plays; the level acts at once, also during a
// recording (engine.setMicGain). The peaks come from SC 10 times a second (SSE level while a track plays, miclevel
// while a mic is on).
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
    row('Mic', 'The input that records the room into its own file, never played', select, status),
    row('Level', 'The mic in its file; the meter shows it after this level',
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
const MARK_HOLD = 2000

// peak 0..1 → '-12.3 dB', '-∞ dB' for silence
export const peakDb = peak => peak > 0 ? `${(20 * Math.log10(peak)).toFixed(1)} dB` : '-∞ dB'

// a level meter of a recorded file: name, peak in dB, a bar, and the mark (held 2 s) once the peak reaches full
const levelMeter = (text, full, mark, title) => {
  const row = Object.assign(document.createElement('div'), { className: 'row', title })
  const db = document.createElement('output')
  const flag = Object.assign(document.createElement('output'), { className: 'mic-warning' })
  row.append(Object.assign(document.createElement('span'), { textContent: text }), flag, db)
  const bar = Object.assign(document.createElement('meter'),
    { min: 0, max: 1, low: 0.5, high: full, optimum: 0.25, value: 0 })
  let markedAt = 0
  const set = peak => {
    bar.value = peak
    db.textContent = peakDb(peak)
    if (peak >= full) markedAt = performance.now()
    flag.textContent = performance.now() - markedAt < MARK_HOLD ? mark : ''
  }
  set(0)
  return { parts: [row, bar], set }
}

export const mountMicPanel = (container, toggle, engine) => {
  const chooser = micChooser(engine)
  const gain = Object.assign(document.createElement('input'), { type: 'range', min: MIC_GAIN_RANGE[0],
    max: MIC_GAIN_RANGE[1], step: 1, value: MIC_GAIN_DEFAULT, title: 'The mic in its file' })
  const gainText = document.createElement('output')
  const levelRow = Object.assign(document.createElement('div'), { className: 'row' })
  levelRow.append(Object.assign(document.createElement('span'), { textContent: 'Mic level' }), gainText)
  const music = levelMeter('Music', 0.99, 'CLIP', 'The recording of the music (<name>.wav): its peak')
  const micMeter = levelMeter('Mic', 10 ** (-1 / 20), 'LIMIT',
    'The mic file (<name>.mic.wav): its peak before the limiter at -1 dBFS')
  const mic = document.createElement('div')
  mic.append(levelRow, gain, ...micMeter.parts)
  container.replaceChildren(chooser.select, chooser.status, mic, ...music.parts)
  let host = {}
  let open = false
  try { open = localStorage.getItem(OPEN_KEY) === '1' } catch {}

  const show = () => {
    container.hidden = !open
    toggle.setAttribute('aria-expanded', String(open))
    toggle.classList.toggle('mic-on', Boolean(host.mic))
    mic.hidden = !host.mic
    if (document.activeElement !== gain) gain.value = host.micGain ?? MIC_GAIN_DEFAULT
    const db = Number(gain.value)
    gainText.textContent = `${db > 0 ? '+' : ''}${db} dB`
    if (!host.mic) micMeter.set(0)
    if (!host.track) music.set(0)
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
    } else if (type === 'miclevel') micMeter.set(data)
    else if (type === 'level') music.set(data)
  }
  // the list is read again every few seconds while the panel is open and SC runs (opening the panel starts SC)
  setInterval(() => { if (open && host.ready && container.offsetParent !== null) chooser.refresh() }, 3000)
  show()
}
