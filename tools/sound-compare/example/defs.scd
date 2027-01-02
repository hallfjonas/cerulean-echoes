// Example voices for the sound comparison: a simple 909-style kick and a noise hi-hat.
// Deliberately plain (no emulation): they show the workflow, they are not candidates for a track.
[
	// Kick: a sine whose pitch falls from `punch` × freq to freq, a short noise click, a soft drive.
	SynthDef(\cmpKick909, { |out = 0, amp = 0.8, freq = 52, punch = 4, sweep = 0.035, decay = 0.45, click = 0.25,
		drive = 1.5|
		var pitch = freq * (1 + ((punch - 1) * Env.perc(0, sweep, curve: -6).ar));
		var body = SinOsc.ar(pitch, 0.5pi) * Env.perc(0.001, decay, curve: -4).ar;
		var tick = HPF.ar(WhiteNoise.ar, 3000) * Env.perc(0, 0.006).ar * click;
		var sig = ((body + tick) * drive).tanh / drive.tanh;
		DetectSilence.ar(sig, 0.0001, 0.1, doneAction: 2);
		Out.ar(out, (sig * amp) ! 2);
	}),
	// Hi-hat: band-passed and high-passed noise with a short decay.
	SynthDef(\cmpHat, { |out = 0, amp = 0.5, decay = 0.08, tone = 9000, bw = 0.6|
		var sig = HPF.ar(BPF.ar(WhiteNoise.ar, tone, bw), 6000) * Env.perc(0.0005, decay, curve: -6).ar;
		DetectSilence.ar(sig, 0.0001, 0.05, doneAction: 2);
		Out.ar(out, (sig * amp) ! 2);
	})
]
