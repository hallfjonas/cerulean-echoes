// The page's part of the event log (event-log.mjs): pageLog(kind, data) queues an event, sent to POST /log once a
// second. watchPageErrors() also logs the page's load and every uncaught error and unhandled rejection. Fail safe: a
// send that fails is dropped, the log never shows up in the page. A text is cut at TEXT_CHARS and a post stays under
// the server's caps (50 events, 32 KB), so an error storm reaches the log in several posts instead of being refused.
const BATCH_EVENTS = 50, BATCH_CHARS = 30 * 1024, TEXT_CHARS = 1000
const queue = []
let timer = null

const clip = value => typeof value === 'string' && value.length > TEXT_CHARS ? value.slice(0, TEXT_CHARS) + '…' : value

const flush = () => {
  timer = null
  const batch = []
  let chars = 2
  while (queue.length && batch.length < BATCH_EVENTS) {
    if (batch.length && chars + queue[0].length + 1 > BATCH_CHARS) break
    chars += queue[0].length + 1
    batch.push(queue.shift())
  }
  try {
    fetch('/log', { method: 'POST', keepalive: true, headers: { 'Content-Type': 'application/json' },
      body: `[${batch.join(',')}]` }).catch(() => {})
  } catch {}
  if (queue.length) timer = setTimeout(flush, 1000)
}

export const pageLog = (kind, data = {}) => {
  try {
    if (queue.length >= 200) return
    const event = { kind, page: location.pathname + location.hash, ...data }
    queue.push(JSON.stringify(Object.fromEntries(Object.entries(event).map(([key, value]) => [key, clip(value)]))))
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
