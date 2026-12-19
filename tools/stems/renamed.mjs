// Stems that moved: sc/stems/renamed.json maps an old stem ref (sc/stems/<sample>/<name>.stem, relative) to its new
// ref, so an old take, Stem Designer project or track still loads. ~ce.stemRef (sc/lib/stems.scd) reads the same file.
// A ref that exists is kept as it is; an unknown ref is returned unchanged (the caller reports it missing).
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const defaultRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')

export const renamedFile = (root = defaultRoot) => path.join(root, 'sc', 'stems', 'renamed.json')

export function renamedStems(root = defaultRoot) {
  const file = renamedFile(root)
  return fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, 'utf8')).renamed ?? {} : {}
}

// Follows chains (a → b → c), at most as many steps as there are entries
export function resolveStemRef(ref, root = defaultRoot, renamed = renamedStems(root)) {
  if (typeof ref !== 'string' || ref.startsWith('draft:')) return ref
  let out = ref
  for (let i = 0; i <= Object.keys(renamed).length; i++) {
    if (fs.existsSync(path.join(root, 'sc', 'stems', out)) || !renamed[out]) return out
    out = renamed[out]
  }
  return out
}
