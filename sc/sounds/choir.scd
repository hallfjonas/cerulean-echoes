// Choir: a named wrapper of the voice sdSynthFx for the stems in sc/stems/choir/ (their column
// code plays the notes). Same SynthDef, parameters and high-pass as sdSynthFx, so a note is the same note
// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.
(~ce.sounds[\sdSynthFx] ?? { ~ce.loadSound(\sdSynthFx) }).copy.putAll((name: \choir, role: \pad,
	about: "choir (stem column code) on the sdSynthFx voice"))
