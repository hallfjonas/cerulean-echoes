// Clap, synthesized as the TR-909 does it: band-passed noise, three short bursts 11 ms apart (the hands), then a tail (the
// room). Nothing is sampled, so Length and Tune have no limits of a file.
//   colour  the band moves up and opens; length  the tail's decay, a very short clap is only the hands
(
name: \drumClap,
role: \clap,
about: "synthesized 909 clap: three bursts of noise and a tail",
mono: false,
hpf: 0,
params: (
	colour: (default: 0.5, spec: [0, 1], label: "Colour", about: "dark ↔ bright"),
	length: (default: 0.5, spec: [0, 1], label: "Length", about: "the hands ↔ a long room"),
	tune:   (default: 0, spec: [-12, 12], label: "Tune", about: "semitones the band moves"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog)"),
),
def: SynthDef(\ce_drumClap, { |out = 0, post = 1, amp = 1, hold = 4, colour = 0.5, length = 0.5, tune = 0, drive = 0, tone = 1|
	var ratio = tune.midiratio, dec = 0.07 * (20 ** length), band = 1150 * (2.2 ** ((colour - 0.5) * 2)) * ratio, pre = 1 + (9 * drive.squared);
	var hands = EnvGen.ar(Env([0, 1, 0.12, 1, 0.12, 1, 0], [0.0007, 0.0103, 0.0007, 0.0103, 0.0007, 0.012], [0, -4, 0, -4, 0, -4]));
	var room = EnvGen.ar(Env([0, 0, 1, 0], [0.022, 0.002, dec], [0, 0, -5])) * (0.25 + (0.5 * length));
	var mid = WhiteNoise.ar, noise = [mid, mid], wide = { WhiteNoise.ar } ! 2, sig, filt;
	filt = { |in, rq| BPF.ar(in, band.clip(150, 9000), rq) + (~ce.hpf(in, (band * 1.8).clip(300, 12000), 1) * (0.05 + (0.3 * colour.squared))) };
	sig = (filt.(noise, 0.75) * hands * 1.5) + (filt.((noise * 0.6) + (wide * 0.6), 0.55) * room * 1.5);
	sig = ~ce.hpf(sig, (band * 0.45).clip(150, 4000), 1);
	sig = sig * ((-6 * (colour - 0.5)) - (5 * (length - 0.5))).dbamp;
	sig = ~ce.softClip(sig * pre * 1.2) / (1 + (2.6 * drive));
	sig = ~ce.lpf(sig, (16000 * Lag.kr(tone, 0.02)).clip(200, 17000), 1) * EnvGen.kr(Env([1, 1, 0], [hold.max(0.01), 0.012]), doneAction: 2) * amp;
	Line.kr(0, 0, dec + 0.08, doneAction: 2);
	OffsetOut.ar(out, sig * post);
}),
)
