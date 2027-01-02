// A hit on the 808 bass drum that rings in lib/kick808ring.scd: no sound of its own. It puts a one-sample pulse
// on the drum's audio bus and its settings on the drum's control buses; the drum goes on ringing when this synth is long gone.
(
name: \kick808Hit,
role: \kick,
about: "strikes the ringing 808 bass drum (lib/kick808ring.scd)",
mono: true,
hpf: 0,
params: (
	bus:    (default: 0, spec: [0, 4095, \lin, 1], label: "Bus", about: "the drum's bus"),
	set:    (default: 0, spec: [0, 4095, \lin, 1], label: "Settings", about: "the first of the drum's eight control buses"),
	accent: (default: 1, spec: [0, 1.5], label: "Accent", about: "how hard it is struck"),
	pitch:  (default: 0, spec: [-12, 12], label: "Pitch", about: "semitones"),
	decay:  (default: 0.9, spec: [0.1, 4, \exp], label: "Decay", about: "seconds until 60 dB quieter"),
	bright: (default: 0.5, spec: [0, 1], label: "Tone", about: "the 808's Tone knob: the click's low-pass, 330 Hz to 6.7 kHz"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted, about the same level"),
	hi:     (default: 14000, spec: [80, 18000, \exp], label: "Low-pass", about: "cutoff"),
	punch:  (default: 0, spec: [-12, 12], label: "Punch", about: "dB of the first 20 ms"),
	weight: (default: 0, spec: [-12, 12], label: "Weight", about: "dB of the body after them"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog, Tension)"),
),
def: SynthDef(\ce_kick808Hit, { |out = 0, post = 1, amp = 1, hold = 0.48, bus = 0, set = 0, accent = 1, pitch = 0, decay = 0.9, bright = 0.5, drive = 0, hi = 14000, tone = 1, punch = 0, weight = 0|
	// one block is enough: the bus keeps the settings, and a hit right after must not be overwritten by this one
	ReplaceOut.kr(set, [bright, pitch.midiratio, decay, drive, ~ce.cutoff(0, hi, hi, tone), amp * post, punch, weight]);
	OffsetOut.ar(bus, Impulse.ar(0) * accent);
	FreeSelf.kr(1);
}),
)
