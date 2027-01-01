// Snare, synthesized as the TR-909 does it: two tones whose pitch falls a little at the strike, and noise through its own
// filter and envelope. Nothing is sampled, so Length and Tune have no limits of a file.
//   colour  dark: the drum's tones; bright: the snares' noise, its low cut rising
//   length  the noise's decay, the tones a little with it
(
name: \drumSnare,
role: \snare,
about: "synthesized 909 snare: two tones and snare noise",
mono: false,
hpf: 0,
params: (
	colour: (default: 0.5, spec: [0, 1], label: "Colour", about: "tone ↔ noise"),
	length: (default: 0.5, spec: [0, 1], label: "Length", about: "short ↔ long"),
	tune:   (default: 0, spec: [-12, 12], label: "Tune", about: "semitones"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog)"),
),
def: SynthDef(\ce_drumSnare, { |out = 0, post = 1, amp = 1, hold = 4, colour = 0.5, length = 0.5, tune = 0, drive = 0, tone = 1|
	var ratio = tune.midiratio, dec = 0.055 * (24 ** length), bodyDec = 0.1 * (2.6 ** length);
	var fall = 1 + EnvGen.ar(Env([0.55, 0], [0.035], -5)), light = ((colour - 0.5) * 2).clip(0, 1), dark = ((0.5 - colour) * 2).clip(0, 1);
	var body = (SinOsc.ar(188 * ratio * fall) * EnvGen.ar(Env([0, 1, 0], [0.0006, bodyDec], [0, -5])))
		+ (SinOsc.ar(334 * ratio * fall, 0.4) * 0.5 * EnvGen.ar(Env([0, 1, 0], [0.0006, bodyDec * 0.6], [0, -5])));
	// the two sides share most of the noise: wide, and still solid in mono
	var mid = WhiteNoise.ar, noise = [mid + (0.35 * WhiteNoise.ar), mid + (0.35 * WhiteNoise.ar)];
	var snap = EnvGen.ar(Env([0, 1, 0.42, 0], [0.0008, 0.018, dec], [0, -3, -4.5]));
	var cut = (7800 * (0.2 ** dark) * (2 ** light) * (ratio ** 0.5) * Lag.kr(tone, 0.02)).clip(200, 17000), sig, pre = 1 + (9 * drive.squared);
	noise = ~ce.lpf(~ce.hpf(noise, 900 * (2.4 ** light) * (ratio ** 0.5), 1), cut, 1) * snap;
	sig = (body * (0.5 - (0.2 * light)) ! 2) + (noise * (0.95 + (0.1 * light) - (0.6 * dark)));
	sig = ~ce.softClip(sig * pre * 1.3) / (1 + (2.6 * drive));
	sig = sig * EnvGen.kr(Env([1, 1, 0], [hold.max(0.01), 0.012]), doneAction: 2) * amp;
	Line.kr(0, 0, dec.max(bodyDec) + 0.06, doneAction: 2);
	OffsetOut.ar(out, sig * post);
}),
)
