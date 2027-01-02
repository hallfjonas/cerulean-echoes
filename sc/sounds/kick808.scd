// The TR-808 bass drum, synthesized: a ringing filter struck by a short pulse. Built on measurements of nine recordings of the real
// one at different Decay and Tone settings (tidal-drum-machines, RolandTR808 bd, 2027-01-01):
//   - the pitch falls from about 300 Hz to 60 Hz in the first 6 ms (the strike), then sinks from 63 to 49.5 Hz while the
//     drum loses energy (the "sigh"): the longer it rings, the longer that takes
//   - it dies away as a ringing filter does, by the same number of dB each second: 60 dB in 0.13 s (Decay 0) to 3.3 s
//   - almost no overtones; the click is the strike through a low-pass (Tone)
(
name: \kick808,
role: \kick,
about: "synthesized TR-808 bass drum: a struck, ringing filter",
mono: true,
hpf: 0,
params: (
	body:   (default: 49.5, spec: [30, 110, \exp], label: "Body", about: "Hz it ends on"),
	pitch:  (default: 0, spec: [-12, 12], label: "Pitch", about: "semitones"),
	decay:  (default: 0.9, spec: [0.1, 4, \exp], label: "Decay", about: "seconds until 60 dB quieter"),
	attack: (default: 0.3, spec: [0, 1], label: "Attack", about: "level of the click"),
	click:  (default: 2500, spec: [200, 9000, \exp], label: "Click tone", about: "low-pass on the click"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted, about the same level"),
	hi:     (default: 14000, spec: [80, 18000, \exp], label: "Low-pass", about: "cutoff"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog, Tension)"),
),
def: SynthDef(\ce_kick808, { |out = 0, post = 1, amp = 1, hold = 0.48, body = 49.5, pitch = 0, decay = 0.9, attack = 0.3, click = 2500, drive = 0,
	hi = 14000, tone = 1|
	var t = Line.ar(0, 8, 8), ring = (t * -60 / decay).dbamp, strike = (t / -0.0027).exp;
	var freq = body * pitch.midiratio * (1 + (0.28 * ring.squared * (t / -0.075).exp)) + (250 * strike);
	// it starts a little below its peak; 0.3 ms in, so the start is a strike and not a digital edge
	var osc = SinOsc.ar(freq) * ring * (1 - (0.22 * strike)) * (t / 0.0003).clip(0, 1);
	// the circuit's small asymmetry: an octave about 33 dB down
	var warm = LeakDC.ar(osc + (0.045 * osc.squared));
	var pulse = LPF.ar(LPF.ar(Trig1.ar(Impulse.ar(0), 0.001), click), click) * 1.6 * attack.squared;
	var pre = 1 + (9 * drive.squared), sig = (warm * 0.62) + HPF.ar(pulse, 200);
	sig = Select.ar(drive > 0.005, [sig, ~ce.softClip(sig * pre) / (0.62 * pre).tanh * 0.62]);
	sig = ~ce.lpf(sig, ~ce.cutoff(0, hi, hi, tone), ~ce.rq(1)) * amp;
	sig = sig * EnvGen.kr(Env([1, 1, 0], [hold.max(0.01), 0.02]), doneAction: 2);
	Line.kr(0, 0, decay.min(7) * 1.3 + 0.05, doneAction: 2);
	OffsetOut.ar(out, sig ! 2 * post);
}),
)
