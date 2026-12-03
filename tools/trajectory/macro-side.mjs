// The Live sidebar's macro summary: the macro under the pointer in the Live view, else the one used last (from the
// view or a controller). The summaries come from GET /macros/manual (macro-manual.mjs), read again on every track load.
const el = (tag, text, className) => Object.assign(document.createElement(tag), { textContent: text, ...className && { className } })
const row = (term, ...nodes) => { const dd = el('dd', ''); dd.append(...nodes); return [el('dt', term), dd] }

export const mountMacroSide = ({ el: box, frame }) => {
  let manual = null, hovered = null, used = null
  const reload = () => fetch('macros/manual', { cache: 'no-store' }).then(r => r.ok ? r.json() : null)
    .then(m => { manual = m; show() }).catch(() => {})
  const show = () => {
    const s = manual?.[hovered ?? used]
    if (!s) return void box.replaceChildren(el('p', 'Hover a macro button in the Live view (Page ▲) to see what it does.', 'hint'))
    const title = el('div', '', 'title')
    title.append(el('strong', s.label), el('span', hovered ? s.function : `${s.function} · last used`, 'tag'))
    const does = el('ul', '')
    does.append(...s.does.map(d => el('li', d)))
    const facts = el('dl', '')
    facts.append(...row('Does', does), ...row('Starts', s.starts), ...row('Lasts', s.lasts), ...row('Ends', s.ends))
    box.replaceChildren(title, el('p', s.about, 'about'), facts)
  }
  addEventListener('message', event => {
    if (event.origin !== location.origin || event.source !== frame().contentWindow) return
    if ('macroHover' in (event.data ?? {})) { hovered = event.data.macroHover || null; show() }
    if (event.data?.macroUsed) { used = event.data.macroUsed; show() }
  })
  reload()
  return { reload }
}
