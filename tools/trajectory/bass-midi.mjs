export const mountBassMidi = (section, output, channel, status) => {
  let state = null
  let pending = false
  let error = ''
  channel.replaceChildren(...Array.from({ length: 16 }, (_, index) => new Option(index + 1, index + 1)))

  const show = visible => { section.hidden = !visible || !state?.supported }
  const render = () => {
    const ports = state?.ports ?? []
    const selected = state?.output ?? ''
    const missing = selected && !ports.some(port => port.id === selected)
    output.replaceChildren(new Option('Internal synth', ''), ...ports.map(port => new Option(port.name, port.id)))
    if (missing) output.add(new Option('Disconnected MIDI output', selected))
    output.value = selected
    channel.value = state?.channel ?? 1
    output.disabled = pending
    channel.disabled = pending
    status.textContent = error || (selected && state?.available === false ? 'Current stem uses internal audio'
      : selected && !state?.connected ? 'MIDI unavailable · internal bass playing'
      : selected ? 'MIDI active · mix audio from the synth’s line output'
      : '')
  }
  const choose = async () => {
    const next = { output: output.value, channel: Number(channel.value) }
    pending = true
    error = ''
    output.disabled = true
    channel.disabled = true
    try {
      const response = await fetch('sc/bass-midi', {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(next)
      })
      if (!response.ok) throw new Error('Rejected MIDI route')
    } catch {
      error = 'Could not change the bass output'
      render()
    } finally {
      pending = false
      output.disabled = false
      channel.disabled = false
    }
  }
  output.addEventListener('change', choose)
  channel.addEventListener('change', choose)
  return { update(next) { state = next; render() }, show }
}
