// Rumble as techno makes it (the rumble of 008, 016 and 030): the kick again, soft, dark and low, and a lot of room on it
// (the room is the strip's, sc/lib/drumrumble.scd). Two layers through one low-pass: a sine that falls onto its note, and the
// 909 kick's own sample, which gives the room something to answer.
//   colour  the low-pass, 40 Hz … 100 Hz (as 030's) … 800 Hz; decay  both layers
(
name: \drumRumble,
role: \sub,
about: "rumble: the kick, low-passed, for a dark room",
mono: true,
hpf: 0,
samples: (bd: "tr909/bd-01.wav"),
params: (
	note:   (default: 33, spec: [21, 57], label: "Note", about: "MIDI note"),
	colour: (default: 0.5, spec: [0, 1], label: "Colour", about: "dark ↔ open"),
	decay:  (default: 0.3, spec: [0.05, 2, \exp], label: "Decay", about: "seconds"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted"),
	duck:   (default: 0, spec: [0, 1], label: "Duck", about: "how far the kick pushes it down"),
	duckBus: (default: 0, spec: [0, 4095, \lin, 1], label: "Duck bus", about: "control bus of the kick's envelope (drumDuck)"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog)"),
),
def: SynthDef(\ce_drumRumble, { |out = 0, post = 1, amp = 1, hold = 1, note = 33, colour = 0.5, decay = 0.3, drive = 0, duck = 0, duckBus = 0,
	tone = 1, bd = 0|
	var env = EnvGen.ar(Env([0, 1, 0], [0.002, decay], [0, -2])), fall = EnvGen.ar(Env([12, 0], [0.05], -3));
	var sine = SinOsc.ar((note + fall).midicps) * env * 0.5;
	var kick = PlayBuf.ar(2, bd, BufRateScale.ir(bd) * (note - 33).midiratio).sum * 0.5 * EnvGen.ar(Env([1, 1, 0], [decay * 0.5, decay])) * 0.35;
	var pre = 1 + (9 * drive.squared), sig;
	sig = ~ce.softClip((sine + kick) * pre) / (1 + (2.2 * drive));
	sig = ~ce.lpf(sig, (100 * (if(colour < 0.5, 6, 64) ** (colour - 0.5)) * Lag.kr(tone, 0.02)).clip(30, 8000), ~ce.rq(1));
	sig = sig * amp * (1 - (duck.clip(0, 1) * Lag.kr(In.kr(duckBus), 0.002)));
	sig = sig * EnvGen.kr(Env([1, 1, 0], [hold.max(0.02), 0.03]), doneAction: 2);
	Line.kr(0, 0, decay * 1.5 + 0.05, doneAction: 2);
	OffsetOut.ar(out, sig ! 2 * post);
}),
)
