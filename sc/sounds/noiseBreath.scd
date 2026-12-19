// Noise breath: a named wrapper of the voice sdNoise for the stems in sc/stems/noiseBreath/ (their column
// code plays the notes). Same SynthDef, parameters and high-pass as sdNoise, so a note is the same note
// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.
(~ce.sounds[\sdNoise] ?? { ~ce.loadSound(\sdNoise) }).copy.putAll((name: \noiseBreath, role: \fx,
	about: "noise breath (stem column code) on the sdNoise voice"))
