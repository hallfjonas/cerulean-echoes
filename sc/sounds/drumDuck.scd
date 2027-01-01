// The kick's push on the low end (sidechain), as a control, not a sound: a kick starts one, it writes 1 → 0 onto a control
// bus, and the low voices (drumLow, `duck`) get quieter by it. Made from the kick's own notes, so it needs no detector and is
// never late.
(
name: \drumDuck,
role: \fx,
about: "silent: the envelope a kick pushes the low end down with",
mono: true,
hpf: 0,
params: (
	bus:  (default: 0, spec: [0, 4095, \lin, 1], label: "Bus", about: "control bus of the envelope"),
	back: (default: 0.2, spec: [0.05, 0.6], label: "Back", about: "seconds until the low end is back"),
),
def: SynthDef(\ce_drumDuck, { |out = 0, post = 1, amp = 1, hold = 1, bus = 0, back = 0.2|
	ReplaceOut.kr(bus, EnvGen.kr(Env([0, 1, 1, 0], [0.002, 0.035, back], [0, 0, 2]), doneAction: 2));
}),
)
