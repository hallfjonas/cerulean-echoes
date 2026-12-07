// The page's "Save state as a track" box: the name it suggests and what the server's answer means for the user.

// 009-house → 009-house-2; 009-house-2 → 009-house-3: the first name after the track's own that no track has
export const nextTrackName = (id, taken) => {
  const base = id.replace(/-\d+$/, '')
  for (let n = 2; ; n++) if (!taken.includes(`${base}-${n}`)) return `${base}-${n}`
}

// { saved } | { needsOverwrite } | { error }: the server answers 409 "<name> exists" for a name that is taken
export const exportOutcome = (status, body, name) => {
  if (status === 200) return { saved: `Saved as ${body.name ?? name}` + (body.replaced ? ' (replaced)' : '') }
  if (status === 409 && /exists$/.test(body?.error ?? '')) return { needsOverwrite: name }
  return { error: body?.error ?? `export: ${status}` }
}
