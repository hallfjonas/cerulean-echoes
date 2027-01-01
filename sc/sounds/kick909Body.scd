// Kick: a synthesized TR-909 body with the attack of the 909 sample. Its parameters are those of the TR-1000's
// analog 909 bass drum (Pitch, Decay, Tune = depth of the pitch envelope, Attack; reference manual, GEN parameters), which
// a sample of 0.47 s cannot follow, plus a drive. Body: a sine whose pitch falls to its note; click:
// the sample above 300 Hz, 60 ms of it; both through one drive and one low-pass (the global tone).
(
name: \kick909Body,
role: \kick,
about: "synthesized 909 body, its attack from the 909 sample; pitch, decay, tune, attack, drive",
mono: true,
hpf: 0,
samples: (bd: "tr909/bd-01.wav"),
params: (
	decay:  (default: 0.35, spec: [0.06, 1.6, \exp], label: "Decay", about: "seconds until the body has died away"),
	attack: (default: 0.4, spec: [0, 1], label: "Attack", about: "soft ↔ clicky"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted, about the same level"),
	pitch:  (default: 0, spec: [-7, 7], label: "Pitch", about: "semitones"),
	tune:   (default: 24, spec: [0, 48], label: "Tune", about: "depth of the pitch envelope: semitones it falls at the start"),
	body:   (default: 33, spec: [24, 48, \lin, 1], label: "Body note", about: "MIDI note of the body (A1 = 33)"),
	hi:     (default: 14000, spec: [80, 18000, \exp], label: "Low-pass", about: "cutoff"),
	punch:  (default: 0, spec: [-12, 12], label: "Punch", about: "dB of the first 20 ms"),
	weight: (default: 0, spec: [-12, 12], label: "Weight", about: "dB of the body after them"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog, Tension)"),
),
def: SynthDef(\ce_kick909Body, { |out = 0, post = 1, amp = 1, hold = 0.48, decay = 0.35, attack = 0.4, drive = 0, pitch = 0,
	tune = 24, body = 33, hi = 14000, tone = 1, bd = 0, punch = 0, weight = 0|
	// the note's values: a turning knob shapes the next hit, not the one that sounds
	var dec = Latch.kr(decay, Impulse.kr(0)).clip(0.03, 3), depth = Latch.kr(tune, Impulse.kr(0));
	var fall = EnvGen.ar(Env([1, 0.35, 0], [0.022, 0.09], [-3, -3])) * depth;
	var env = EnvGen.ar(Env([0, 1, 1, 0], [0.0008, 0.012, dec], [0, 0, -4.5]));
	var osc = SinOsc.ar((body + Lag.kr(pitch, 0.02) + fall).midicps) * env * 0.62;
	var click = HPF.ar(PlayBuf.ar(2, bd, BufRateScale.ir(bd)).sum * 0.5, 300) * EnvGen.ar(Env([1, 1, 0], [0.01, 0.05], -3)) * 4 * attack.squared;
	var pre = 1 + (14 * drive.squared), sig = (osc + click) * ~ce.kickShape(Line.ar(0, 8, 8), punch, weight);
	sig = (sig * pre).tanh / (0.62 * pre).tanh * 0.62 / (1 + (0.6 * drive));
	sig = ~ce.lpf(sig, ~ce.cutoff(0, hi, hi, tone), ~ce.rq(1)) * amp;
	// the next kick (hold) ends this one softly
	sig = sig * EnvGen.kr(Env([1, 1, 0], [hold.max(0.01), 0.02]), doneAction: 2);
	OffsetOut.ar(out, sig ! 2 * post);
}),
)
