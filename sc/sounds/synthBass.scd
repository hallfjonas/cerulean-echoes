// Sparse bass, Funk bass, Groove bass: a named wrapper of the voice sdSynthMod for the stems in sc/stems/synthBass/ (their column
// code plays the notes). Same SynthDef, parameters and high-pass as sdSynthMod, so a note is the same note
// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.
(~ce.sounds[\sdSynthMod] ?? { ~ce.loadSound(\sdSynthMod) }).copy.putAll((name: \synthBass, role: \bass,
	about: "sparse bass, funk bass, groove bass (stem column code) on the sdSynthMod voice"))
