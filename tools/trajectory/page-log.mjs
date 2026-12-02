// The page's part of the event log (event-log.mjs): pageLog(kind, data) queues an event, sent to POST /log once a
// second. watchPageErrors() also logs the page's load and every uncaught error and unhandled rejection. Fail safe: a
// send that fails is dropped, the log never shows up in the page.
const queue = []
let timer = null

const flush = () => {
  timer = null
  const events = queue.splice(0, 50)
  try {
    fetch('/log', { method: 'POST', keepalive: true, headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(events) }).catch(() => {})
  } catch {}
  if (queue.length) timer = setTimeout(flush, 1000)
}

export const pageLog = (kind, data = {}) => {
  try {
    if (queue.length >= 200) return
    queue.push({ kind, page: location.pathname + location.hash, ...data })
    timer ??= setTimeout(flush, 1000)
  } catch {}
}

const stack = error => String(error?.stack ?? '').split('\n').slice(0, 6).join('\n') || undefined

export const watchPageErrors = () => {
  pageLog('page-load', { agent: navigator.userAgent })
  addEventListener('error', event => pageLog('error', { message: event.message,
    at: `${event.filename}:${event.lineno}:${event.colno}`, stack: stack(event.error) }))
  addEventListener('unhandledrejection', event => pageLog('rejection', { message: String(event.reason?.message ?? event.reason),
    stack: stack(event.reason) }))
}
