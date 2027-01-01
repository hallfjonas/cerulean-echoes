// A drum machine's sample voice (sc/lib/drummachine.scd): one hit of a 909 / 727 / 808 / 707 one-shot with the four
// controls every drum has. In the middle (0.5) colour and length leave the sample exactly as it is.
//   colour  below the middle a low-pass closes (down to `floor`, so a hat stays audible), above it a high shelf lifts
//   length  below the middle the tail falls faster, above it the tail is lifted (a sample cannot ring longer than it is)
//   tune    the playback speed, in semitones
//   drive   a soft clipper at about the same level
// hold ends the hit softly: a closed hat cuts the open one.
(
name: \drumSample,
role: \perc,
about: "one drum hit from a sample: colour, length, tune, drive",
mono: false,
hpf: 0,
files: ["tr909/cp-00.wav", "tr909/sd-00.wav", "tr909/rim-00.wav", "tr909/hh-00.wav", "tr909/oh-00.wav", "tr909/rd-00.wav",
	"tr727/perc-00.wav", "tr727/perc-01.wav", "tr727/perc-02.wav", "tr727/perc-03.wav", "tr727/perc-04.wav",
	"tr727/sh-00.wav", "tr727/sh-01.wav"],
params: (
	buf:    (default: 0, spec: [0, 1023, \lin, 1], label: "Buffer", about: "2-channel sample buffer"),
	colour: (default: 0.5, spec: [0, 1], label: "Colour", about: "dark ↔ bright, 0.5 = the sample"),
	length: (default: 0.5, spec: [0, 1], label: "Length", about: "short ↔ long, 0.5 = the sample"),
	tune:   (default: 0, spec: [-12, 12], label: "Tune", about: "semitones"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted"),
	floor:  (default: 600, spec: [60, 18000, \exp], label: "Darkest", about: "the low-pass at colour 0"),
	pan:    (default: 0, spec: [-1, 1], label: "Pan", about: "left ↔ right"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog)"),
),
def: SynthDef(\ce_drumSample, { |out = 0, post = 1, amp = 1, hold = 4, buf = 0, colour = 0.5, length = 0.5, tune = 0, drive = 0,
	pan = 0, tone = 1, floor = 600|
	var rate = tune.midiratio, dur = BufDur.ir(buf) / rate, t = Line.ar(0, dur, dur);
	var dark = ((0.5 - colour) * 2).clip(0, 1), light = ((colour - 0.5) * 2).clip(0, 1);
	var short = ((0.5 - length) * 2).clip(0, 1), long = ((length - 0.5) * 2).clip(0, 1);
	var sig = PlayBuf.ar(2, buf, BufRateScale.ir(buf) * rate), pre = 1 + (12 * drive.squared), cut;
	// dB along the hit, after its first 8 ms: up to -450 dB a second when short, +12 dB at the end of the sample when long
	sig = sig * (((t - 0.008).max(0) * (450 * (short ** 1.5)).neg) + (12 * long * (t / dur))).dbamp;
	sig = BHiShelf.ar(sig, 3500, 1, 8 * light) * (-2.5 * light).dbamp;
	sig = (sig * pre).tanh / (1 + (3.8 * drive.squared));
	cut = (18000 * ((floor / 18000) ** dark) * Lag.kr(tone, 0.02)).clip(60, 18000);
	sig = Select.ar(cut >= 17900, [LPF.ar(LPF.ar(sig, cut), cut), sig]);
	sig = Balance2.ar(sig[0], sig[1], pan) * amp;
	sig = sig * EnvGen.kr(Env([1, 1, 0], [hold.max(0.01), 0.012]), doneAction: 2);
	Line.kr(0, 0, dur + 0.02, doneAction: 2);
	OffsetOut.ar(out, sig * post);
}),
)
