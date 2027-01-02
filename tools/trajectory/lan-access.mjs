// Opening the player on an iPad (or any other device) in the same network. Off by default: the server then listens on
// this machine only. CE_LAN=1 opens it to the network, behind a key: the server prints one address per network
// interface with ?key=…; opening it sets a cookie and the page then works like the local one.
// A request from the network passes only with the key, and never changes the LOCAL_ONLY routes.
import crypto from 'crypto'
import os from 'os'

const COOKIE = 'ce_key'
// what acts on the Mac itself: ending the player, changing the recordings folder (reading it is fine)
const LOCAL_ONLY = ['/quit', '/settings/recordings-folder', '/settings/recordings-folder/pick']

export const lanAddresses = (interfaces = os.networkInterfaces()) => Object.values(interfaces).flat()
  .filter(({ family, internal, address }) => family === 'IPv4' && !internal && !address.startsWith('169.254.'))
  .map(({ address }) => address)

const same = (a, b) => {
  const [left, right] = [a, b].map(text => crypto.createHash('sha256').update(String(text)).digest())
  return crypto.timingSafeEqual(left, right)
}
const cookieOf = request => (request.headers.cookie ?? '').split(/;\s*/)
  .find(part => part.startsWith(COOKIE + '='))?.slice(COOKIE.length + 1)

export const createLanAccess = ({ port, enabled = process.env.CE_LAN === '1', addresses = lanAddresses,
  key = crypto.randomBytes(4).toString('hex') }) => {
  const localHosts = [`localhost:${port}`, `127.0.0.1:${port}`]
  // read per request: the Mac can join another network while the player runs
  const hosts = () => enabled ? [...localHosts, ...addresses().map(address => `${address}:${port}`)] : localHosts
  const isLoopback = request => ['127.0.0.1', '::1', '::ffff:127.0.0.1'].includes(request.socket.remoteAddress)

  // the page's own requests: the Host is this server, and the Origin (if sent) is the same host
  const fromOwnPage = request => hosts().includes(request.headers.host) &&
    (!request.headers.origin || request.headers.origin === 'http://' + request.headers.host ||
      (localHosts.includes(request.headers.host) && localHosts.some(host => request.headers.origin === 'http://' + host)))

  // answers a network request that may not pass (true = answered); a local request always passes
  const refuse = (request, response, url) => {
    if (isLoopback(request)) return false
    const deny = text => { response.writeHead(403, { 'Content-Type': 'text/plain' }).end(text); return true }
    if (!hosts().includes(request.headers.host)) return deny('forbidden')
    const given = url.searchParams.get('key')
    if (given !== null && same(given, key)) {
      response.writeHead(302, { 'Set-Cookie': `${COOKIE}=${key}; Path=/; HttpOnly; SameSite=Strict`, Location: '/' }).end()
      return true
    }
    if (!same(cookieOf(request) ?? '', key)) return deny('Open the address with ?key=… that the player printed on the Mac.')
    if (LOCAL_ONLY.includes(url.pathname) && request.method !== 'GET') return deny('only on the Mac')
    return false
  }

  return { enabled, bind: enabled ? '0.0.0.0' : '127.0.0.1', fromOwnPage, refuse,
    urls: () => enabled ? addresses().map(address => `http://${address}:${port}/?key=${key}`) : [] }
}
