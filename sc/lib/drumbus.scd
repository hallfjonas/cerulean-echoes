// The drum machine's bus (drummachine.scd): everything it plays goes through this before the master: drive, compressor,
// filter, the order of a desk. Each at 0 (the filter in its middle) leaves the sound bit for bit as it is.
//   cut    0 … 0.5 … 1: a 24 dB low-pass closes (down to 90 Hz), open, a 24 dB high-pass opens (up to 3 kHz), both with a
//          little resonance that grows on the way
//   comp   a hard compressor mixed in under the sound: room, tails and quiet strokes come up, the loud ones stay; it listens
//          above 110 Hz more than below, so the kick does not pump the hats away
//   drive  a soft, slightly asymmetric clipper, its level evened out
(
~ce.defs[\ce_drumBus] = SynthDef(\ce_drumBus, { |bus, cut = 0.5, comp = 0, drive = 0|
	var dry = In.ar(bus, 2), sig = dry, x = Lag2.kr(cut, 0.03) - 0.5, c = Lag.kr(comp, 0.05), d = Lag.kr(drive, 0.05);
	var down = ((x.neg - 0.02) / 0.48).clip(0, 1), up = ((x - 0.02) / 0.48).clip(0, 1), pre, wet, det, over, gain, lo, hi, res;
	// drive: the quiet part of the knob fades it in
	pre = 0.7 * (1 + (9 * d.squared));
	wet = ~ce.softClip((sig * pre) + (0.06 * d)) - (0.06 * d).tanh;
	wet = LeakDC.ar(wet) / pre.tanh * 0.75 * (2.6 - (4 * d)).dbamp * (1 - (0.35 * d));
	// the clipper is a third of a millisecond late: the clean sound waits for it
	sig = XFade2.ar(DelayN.ar(sig, 0.002, ~ce.softClipDelay), wet, (d * 5).clip(0, 1) * 2 - 1);
	// compressor: both sides together, a hard one (1.5 ms in, 90 ms out, 8:1) mixed under the sound itself, so the strokes
	// stay and everything between them comes up
	det = sig.sum * 0.5; det = (HPF.ar(det, 110) + (0.4 * LPF.ar(det, 110))).abs;
	det = Amplitude.ar(det, 0.0015, 0.09).max(0.00001).ampdb;
	over = (det + 26).max(0);
	gain = (over * -0.875).dbamp * 9.dbamp;
	sig = (sig * (1 - (0.45 * c))) + (HPF.ar(sig, 35) * gain * c);
	// filter
	lo = 18000 * ((90 / 18000) ** down); hi = 25 * ((3000 / 25) ** up);
	res = 1 - (0.45 * (down.max(up) * 2).clip(0, 1));
	wet = ~ce.lpf(~ce.lpf(sig, lo, 1.85), lo, 0.765 * res);
	sig = XFade2.ar(sig, wet, (down * 40).clip(0, 1) * 2 - 1);
	wet = ~ce.hpf(~ce.hpf(sig, hi, 1.85), hi, 0.765 * res);
	sig = XFade2.ar(sig, wet, (up * 40).clip(0, 1) * 2 - 1);
	ReplaceOut.ar(bus, sig);
});
)
