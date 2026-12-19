// Key F: fullscreen on / off. The app's window (Cerulean Echoes.app, a WKWebView; its own full screen is Ctrl-Cmd-F) has
// no Fullscreen API: there the key does nothing instead of throwing (the page error of 2026-12-18:
// "document.body.requestFullscreen is not a function"); a browser that refuses (no user gesture) rejects its promise,
// which is caught too.
// Returns whether a request was made.
export function toggleFullscreen(doc = globalThis.document) {
  const on = Boolean(doc?.fullscreenElement)
  const target = on ? doc : doc?.body
  const call = on ? doc?.exitFullscreen : doc?.body?.requestFullscreen
  if (typeof call !== 'function') return false
  try {
    const answer = call.call(target)
    if (answer && typeof answer.catch === 'function') answer.catch(() => {})
    return true
  } catch {
    return false
  }
}
