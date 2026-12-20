// Export the player's state as a stem track: sc/tracks/<name>/<name>.track = the source track with the stems on the
// slots now and a "start" block (faders, knobs, pattern buttons, page knobs, mutes; sc/lib/pause.scd) that the load
// applies before the first note. The frame is copied next to it. A new name never overwrites; an existing track (also
// the source itself) is replaced only with overwrite: true, which the page asks the user for.
import fs from 'fs'
import path from 'path'

export const TRACK_NAME = /^\d{3}-[a-z0-9]+(-[a-z0-9]+)*$/

const nonEmpty = value => {
  if (Array.isArray(value)) return value.length > 0
  return value && typeof value === 'object' ? Object.keys(value).length > 0 : value !== undefined
}

export const startBlock = start =>
  Object.fromEntries(Object.entries(start ?? {}).filter(([, value]) => nonEmpty(value)))

export const exportedTrack = (source, snapshot, name) => {
  const { start: _old, ...rest } = source
  const slots = nonEmpty(snapshot.slots) ? snapshot.slots : source.slots
  const track = { ...rest, name, slots }
  const start = startBlock(snapshot.start)
  if (Object.keys(start).length) track.start = start
  if (track.frame) track.frame = `${name}-frame.scd`
  return track
}

export const exportTrack = ({ repo, sourceFile, snapshot, name, overwrite = false }) => {
  const fail = (status, message) => Object.assign(new Error(message), { status })
  if (!TRACK_NAME.test(name ?? '')) {
    throw fail(400, 'Name: three digits, then lowercase words with dashes, like 009-house-4')
  }
  const extension = path.extname(sourceFile ?? '')
  if (extension !== '.track' && extension !== '.instrument') throw fail(409, 'Only a stem track or a supported instrument can be exported')
  if (!snapshot) throw fail(409, 'Nothing to export: pause or stop a track first')
  const source = JSON.parse(fs.readFileSync(sourceFile, 'utf8'))
  if (extension === '.instrument' && source.performanceLayout !== true) throw fail(409, 'This instrument does not support saving yet')
  const dir = path.join(repo, 'sc', 'tracks', name)
  const file = path.join(dir, name + extension)
  const exists = fs.existsSync(file)
  if (exists && !overwrite) throw fail(409, `${name} exists`)
  const track = exportedTrack(source, snapshot, name)
  const frameFrom = path.join(path.dirname(sourceFile), source.frame)
  const frameTo = path.join(dir, track.frame)
  fs.mkdirSync(dir, { recursive: true })
  if (path.resolve(frameFrom) !== path.resolve(frameTo)) fs.copyFileSync(frameFrom, frameTo)
  const temporary = `${file}.${process.pid}.tmp`
  fs.writeFileSync(temporary, JSON.stringify(track, null, 2) + '\n')
  fs.renameSync(temporary, file)
  return { name, file, replaced: exists }
}
