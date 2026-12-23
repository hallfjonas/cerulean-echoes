// Clap: the TR-909 clap, rim shot, snare and open hat, two TR-727 shakers (tidal-drum-machines) and
// four strokes of a hand shaker (VCSL; sc/samples/CREDITS.md) on the sampler voice sdSample.
~ce.loadSound(\sdSample).copy.putAll((name: \clap909, role: \clap,
	about: "TR-909 clap, rim, snare and open hat, TR-727 and hand shakers on the sdSample voice",
	files: ["tr909/cp-00.wav", "tr909/rim-00.wav", "tr909/sd-00.wav", "tr727/sh-00.wav", "tr727/sh-01.wav", "tr909/oh-00.wav", "tr909/hh-00.wav",
		"vcsl/shaker_small/Mid_ShakerDouble_Down_rr1.flac", "vcsl/shaker_small/Mid_ShakerDouble_Down_rr2.flac", "vcsl/shaker_small/Mid_ShakerLowFaster_Up_rr1.flac", "vcsl/shaker_small/Mid_ShakerLowFaster_Up_rr2.flac"]))
