// 909 clap: a named wrapper of the voice sdSampleMod for the stems in sc/stems/clap909Mod/ (their column
// code plays the notes). Same SynthDef, parameters and high-pass as sdSampleMod, so a note is the same note
// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.
(~ce.sounds[\sdSampleMod] ?? { ~ce.loadSound(\sdSampleMod) }).copy.putAll((name: \clap909Mod, role: \clap,
	about: "909 clap (stem column code) on the sdSampleMod voice"))
