// Reads the output of sc-test/check-sounds.scd: OK / SKIP / WARN / FAIL lines, one per sound.
export function summarizeSounds(output) {
  const lines = output.split('\n')
  const pick = tag => lines.filter(l => l.startsWith(tag + ' ')).map(l => l.slice(tag.length + 1))
  const [ok, skipped, warned, failed] = ['OK', 'SKIP', 'WARN', 'FAIL'].map(pick)
  return { ok, skipped, warned, failed }
}
// status and one-line detail for verify-sc: only a FAIL fails; skips and warnings are listed
export function soundsLine(output, exitCode) {
  const { ok, skipped, warned, failed } = summarizeSounds(output)
  if (!ok.length && !skipped.length && !warned.length && !failed.length) return ['FAIL', 'no result (sclang crashed?)']
  if (failed.length || exitCode !== 0) return ['FAIL', failed.join(' | ') || `exit code ${exitCode}`]
  const parts = [`${ok.length} sounds`]
  if (skipped.length) parts.push(`skipped (missing UGen): ${skipped.map(s => s.split(':')[0]).join(', ')}`)
  if (warned.length) parts.push(`${warned.length} warnings: ${warned.join(' | ')}`)
  return ['ok', parts.join('; ')]
}
