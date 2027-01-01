// The low end under a kick (sc/lib/drummachine.scd): a sine with a soft start, no click. Two uses: the rumble (noise in
// it, dark) and the sub (a clean tone).
//   colour  rumble: the low-pass opens; sub: harmonics, so that small speakers show it
(
name: \drumLow,
role: \sub,
about: "low tone without a click: rumble (with noise) or sub",
mono: true,
hpf: 0,
params: (
	note:   (default: 33, spec: [21, 57], label: "Note", about: "MIDI note"),
	colour: (default: 0.5, spec: [0, 1], label: "Colour", about: "dark ↔ bright"),
	decay:  (default: 0.25, spec: [0.05, 2, \exp], label: "Decay", about: "seconds"),
	attack: (default: 0.012, spec: [0.001, 0.1, \exp], label: "Attack", about: "seconds"),
	noise:  (default: 0, spec: [0, 1], label: "Noise", about: "tone ↔ rumble"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted"),
	duck:   (default: 0, spec: [0, 1], label: "Duck", about: "how far the kick pushes it down"),
	duckBus: (default: 0, spec: [0, 4095, \lin, 1], label: "Duck bus", about: "control bus of the kick's envelope (drumDuck)"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog)"),
),
def: SynthDef(\ce_drumLow, { |out = 0, post = 1, amp = 1, hold = 1, note = 33, colour = 0.5, decay = 0.25, attack = 0.012,
	noise = 0, drive = 0, duck = 0, duckBus = 0, tone = 1|
	var env = EnvGen.ar(Env([0, 1, 0], [attack, decay], [0, -4])), freq = note.midicps;
	var osc = SinOsc.ar(freq), pre = 1 + (5 * colour.squared * (1 - noise)) + (10 * drive.squared), sig;
	var low = LPF.ar(BrownNoise.ar * 3, 70 * (8 ** colour));
	sig = (osc * (1 - (0.45 * noise))) + (low * noise);
	sig = ~ce.softClip(sig * pre) / pre.tanh;
	sig = LPF.ar(sig, (freq * 3 * (6 ** colour) * Lag.kr(tone, 0.02)).clip(40, 8000)) * env * 0.55 * amp * (1 - (duck.clip(0, 1) * Lag.kr(In.kr(duckBus), 0.002)));
	sig = sig * EnvGen.kr(Env([1, 1, 0], [hold.max(0.02), 0.03]), doneAction: 2);
	Line.kr(0, 0, attack + decay + 0.02, doneAction: 2);
	OffsetOut.ar(out, sig ! 2 * post);
}),
)
