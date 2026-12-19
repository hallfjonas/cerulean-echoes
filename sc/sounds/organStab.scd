// Organ stab: a named wrapper of the voice sdSynthMod for the stems in sc/stems/organStab/ (their column
// code plays the notes). Same SynthDef, parameters and high-pass as sdSynthMod, so a note is the same note
// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.
(~ce.sounds[\sdSynthMod] ?? { ~ce.loadSound(\sdSynthMod) }).copy.putAll((name: \organStab, role: \chords,
	about: "organ stab (stem column code) on the sdSynthMod voice"))
