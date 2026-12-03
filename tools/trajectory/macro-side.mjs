// The Live sidebar's macro summary: the macro under the pointer in the Live view, else the one used last (from the
// view or a controller). The summaries come from GET /macros/manual (macro-manual.mjs), read again on every track load.
const line = (tag, text, cls) => Object.assign(document.createElement(tag), { textContent: text, ...cls && { className: cls } })

export const mountMacroSide = ({ el, frame }) => {
  let manual = null, hovered = null, used = null
  const reload = () => fetch('macros/manual', { cache: 'no-store' }).then(r => r.ok ? r.json() : null)
    .then(m => { manual = m; show() }).catch(() => {})
  const show = () => {
    const s = manual?.[hovered ?? used]
    if (!s) return void el.replaceChildren(line('p', 'Hover a macro button in the Live view (Page ▲) to read what it does.', 'hint'))
    const does = document.createElement('ul')
    does.replaceChildren(...s.does.map(d => line('li', d)))
    el.replaceChildren(line('h3', `${s.label} · ${hovered ? s.where : 'last used'}`), line('p', s.about),
      line('p', `${s.function}; ${s.colour}`, 'dim'), line('p', s.timing, 'dim'), does, line('p', s.shape, 'dim'))
  }
  addEventListener('message', event => {
    if (event.origin !== location.origin || event.source !== frame().contentWindow) return
    if ('macroHover' in (event.data ?? {})) { hovered = event.data.macroHover || null; show() }
    if (event.data?.macroUsed) { used = event.data.macroUsed; show() }
  })
  reload()
  return { reload }
}
