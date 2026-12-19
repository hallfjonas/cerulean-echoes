// Shimmer vibe: a named wrapper of the voice sdSampleFx for the stems in sc/stems/shimmerVibe/ (their column
// code plays the notes). Same SynthDef, parameters and high-pass as sdSampleFx, so a note is the same note
// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.
(~ce.sounds[\sdSampleFx] ?? { ~ce.loadSound(\sdSampleFx) }).copy.putAll((name: \shimmerVibe, role: \texture,
	about: "shimmer vibe (stem column code) on the sdSampleFx voice"))
