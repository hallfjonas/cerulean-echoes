// Breakbeat: a named wrapper of the voice sdSample for the stems in sc/stems/breakbeat/ (their column
// code plays the notes). Same SynthDef, parameters and high-pass as sdSample, so a note is the same note
// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.
(~ce.sounds[\sdSample] ?? { ~ce.loadSound(\sdSample) }).copy.putAll((name: \breakbeat, role: \perc,
	about: "breakbeat (stem column code) on the sdSample voice"))
