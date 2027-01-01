// A drum machine's sample voice (sc/lib/drummachine.scd): one hit of a 909 / 727 one-shot (the real 909 plays samples for
// its hats and its ride too). In the middle (0.5) colour and length leave the sample as it is.
//   colour  below the middle a low-pass closes, above it the lows leave, the highs rise and a soft clipper adds overtones, all
//           of it around `centre`, where the sound of this drum lives (a conga at 250 Hz, a hat at 6 kHz)
//   length  below the middle the tail falls faster; above it the drum rings on: its own tail is lifted (`lift`), and a tail
//           is added under it: a sine at `ring` Hz (a skin, a bell), another sample (`tail`: the open hat's under the
//           closed one) or noise (`hiss`: a shaker)
//   tune    the playback speed, in semitones
//   drive   a soft clipper at about the same level
// hold ends the hit softly: a closed hat cuts the open one. `skip` jumps over the silence some files start with.
(
name: \drumSample,
role: \perc,
about: "one drum hit from a sample: colour, length, tune, drive",
mono: false,
hpf: 0,
files: ["tr909/rim-00.wav", "tr909/hh-00.wav", "tr909/oh-00.wav", "tr909/rd-00.wav",
	"tr727/perc-00.wav", "tr727/perc-01.wav", "tr727/perc-02.wav", "tr727/perc-03.wav", "tr727/perc-04.wav",
	"tr727/sh-00.wav", "tr727/sh-01.wav"],
params: (
	buf:    (default: 0, spec: [0, 1023, \lin, 1], label: "Buffer", about: "2-channel sample buffer"),
	tail:   (default: 0, spec: [0, 1023, \lin, 1], label: "Tail buffer", about: "the sample of the added tail (tailAmp)"),
	skip:   (default: 0, spec: [0, 0.1], label: "Skip", about: "seconds of silence at the file's start"),
	colour: (default: 0.5, spec: [0, 1], label: "Colour", about: "dark ↔ bright, 0.5 = the sample"),
	length: (default: 0.5, spec: [0, 1], label: "Length", about: "short ↔ long, 0.5 = the sample"),
	tune:   (default: 0, spec: [-24, 24], label: "Tune", about: "semitones"),
	drive:  (default: 0, spec: [0, 1], label: "Drive", about: "clean ↔ distorted"),
	centre: (default: 1500, spec: [60, 12000, \exp], label: "Centre", about: "the frequency colour works around"),
	peak:   (default: 0.008, spec: [0.001, 0.1, \exp], label: "Peak", about: "seconds a short length leaves untouched"),
	low:    (default: 30, spec: [20, 2000, \exp], label: "Low cut", about: "rumble and DC below it go"),
	lift:   (default: 6, spec: [0, 18], label: "Lift", about: "dB the sample's own tail rises at length 1"),
	ring:   (default: 0, spec: [0, 8000], label: "Ring", about: "Hz of the added tone"),
	ringAmp: (default: 0, spec: [0, 1], label: "Ring level", about: "level of the added tone at length 1"),
	tailAmp: (default: 0, spec: [0, 2], label: "Tail level", about: "level of the added sample at length 1"),
	hiss:   (default: 0, spec: [0, 1], label: "Hiss", about: "level of the added noise at length 1"),
	ext:    (default: 0.5, spec: [0.05, 2, \exp], label: "Tail time", about: "seconds the added tail takes at length 1"),
	level:  (default: 1, spec: [0.05, 1], label: "File level", about: "the file's peak: drive and colour work from there"),
	pan:    (default: 0, spec: [-1, 1], label: "Pan", about: "left ↔ right"),
	tone:   (default: 1, spec: [0.05, 2.5, \exp], label: "Tone", about: "global factor (Fog)"),
),
def: SynthDef(\ce_drumSample, { |out = 0, post = 1, amp = 1, hold = 4, buf = 0, tail = 0, skip = 0, colour = 0.5, length = 0.5,
	tune = 0, drive = 0, centre = 1500, peak = 0.008, low = 30, lift = 6, ring = 0, ringAmp = 0, tailAmp = 0, hiss = 0, ext = 0.5, level = 1, pan = 0, tone = 1|
	var rate = tune.midiratio, dur = (BufDur.ir(buf) - skip) / rate, dark = ((0.5 - colour) * 2).clip(0, 1), light = ((colour - 0.5) * 2).clip(0, 1);
	var short = ((0.5 - length) * 2).clip(0, 1), long = ((length - 0.5) * 2).clip(0, 1), time = (0.06 + (ext * long)), all = dur.max(time + 0.05);
	var t = Line.ar(0, all, all), pre = 1 + (12 * drive.squared) + (3 * light), cut, top = (centre * 8).min(18000), under;
	var sig = PlayBuf.ar(2, buf, BufRateScale.ir(buf) * rate, 1, skip * BufSampleRate.ir(buf));
	// 1.5 ms in and out, so a cut file never clicks
	sig = sig * EnvGen.ar(Env([0, 1, 1, 0], [0.0008, (dur - 0.0058).max(0.001), 0.005]));
	sig = sig * (((t - peak).max(0) * (400 * (short ** 1.5)).neg) + (4 * short) + (lift * long * (t / dur).clip(0, 1))).dbamp;
	under = (SinOsc.ar(ring * rate) * ringAmp ! 2) + (PlayBuf.ar(2, tail, BufRateScale.ir(tail) * rate) * tailAmp)
		+ (BPF.ar({ WhiteNoise.ar } ! 2, (centre * rate).min(16000), 0.6) * hiss);
	sig = sig + (under * long.sqrt * EnvGen.ar(Env([0, 1, 0], [0.006, time], [0, -4.5])));
	sig = ~ce.hpf(sig, low, 1);
	sig = BHiShelf.ar(BLowShelf.ar(sig, centre * 0.8, 1, -7 * light), (centre * 1.6).min(9000), 1, 8 * light);
	// a quiet file meets the clipper as loud as a full one
	sig = ~ce.softClip(sig * pre / level) / (1 + (3.8 * drive.squared) + (1.5 * light)) * level;
	// louder in the middle of drive, quieter at its end: evened out
	sig = sig * SelectX.kr(drive * 4, [0, -1.8, -2.2, -0.4, 1.5]).dbamp;
	cut = (top * ((centre * 0.9 / top) ** dark) * Lag.kr(tone, 0.02)).clip(60, 18000);
	sig = Select.ar((dark > 0.01) + (tone < 0.99) > 0, [sig, LPF.ar(LPF.ar(sig, cut), cut) * (4 * dark).dbamp]);
	sig = Balance2.ar(sig[0], sig[1], pan) * amp;
	sig = sig * EnvGen.kr(Env([1, 1, 0], [hold.max(0.01), 0.012]), doneAction: 2);
	Line.kr(0, 0, all + 0.02, doneAction: 2);
	OffsetOut.ar(out, sig * post);
}),
)
