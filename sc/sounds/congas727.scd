// Congas: the TR-727 conga low, bongos high / low and agogo high / low, the TR-808 cowbell and a Visco space drum
// (tidal-drum-machines) on the sampler voice sdSample.
~ce.loadSound(\sdSample).copy.putAll((name: \congas727, role: \perc,
	about: "TR-727 conga, bongos and agogo, 808 cowbell, a space drum on the sdSample voice",
	files: ["tr727/perc-02.wav", "tr727/perc-03.wav", "tr727/perc-04.wav", "tr727/perc-00.wav", "tr727/perc-01.wav",
		"tr808/cb-00.wav", "viscospacedrum/misc-00.wav"]))
