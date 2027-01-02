// The drum machine's bus (drummachine.scd): everything it plays goes through this before the master: compressor, then
// the two filters. Each at 0 leaves the sound bit for bit as it is.
//   lpf    0 = open … 1: a 24 dB low-pass closes, down to 90 Hz
//   hpf    0 = open … 1: a 24 dB high-pass opens, up to 3 kHz; both with a little resonance that grows on the way
//   comp   a hard compressor mixed in under the sound: room, tails and quiet strokes come up, the loud ones stay; it listens
//          above 110 Hz more than below, so the kick does not pump the hats away
(
// The filters are the plugin CeSvf (../plugins/); without it they are two biquads each, which jump when they are moved fast.
~ce.drumBusDef = { |self, svf| SynthDef(\ce_drumBus, { |bus, lpf = 0, hpf = 0, comp = 0|
	var dry = In.ar(bus, 2), sig = dry, c = Lag.kr(comp, 0.05), wet, det, over, gain, lo, hi, res;
	// the first 2 % do nothing: open is open
	var down = ((Lag2.kr(lpf, 0.03) - 0.02) / 0.98).clip(0, 1), up = ((Lag2.kr(hpf, 0.03) - 0.02) / 0.98).clip(0, 1);
	// compressor: both sides together, a hard one (1.5 ms in, 90 ms out, 8:1) mixed under the sound itself, so the strokes
	// stay and everything between them comes up
	det = sig.sum * 0.5; det = (HPF.ar(det, 110) + (0.4 * LPF.ar(det, 110))).abs;
	det = Amplitude.ar(det, 0.0015, 0.09).max(0.00001).ampdb;
	over = (det + 26).max(0);
	gain = (over * -0.875).dbamp * 9.dbamp;
	sig = (sig * (1 - (0.45 * c))) + (HPF.ar(sig, 35) * gain * c);
	// filter
	lo = 18000 * ((90 / 18000) ** down); hi = 25 * ((3000 / 25) ** up);
	res = { |x| 1 - (0.45 * (x * 2).clip(0, 1)) };
	if(svf) {
		// one of them at 0 while the other moves: out of hearing, not at the end of its range
		lo = lo + (5500 * (1 - (down * 40).clip(0, 1))); hi = hi * (up * 40).clip(0, 1);
		wet = ~ce.pluginUGen(2, [sig[0], sig[1], lo, 0.765 * res.(down), hi, 0.765 * res.(up), 0.3]);
		sig = XFade2.ar(sig, wet, (down.max(up) * 40).clip(0, 1) * 2 - 1)
	} {
		wet = ~ce.lpf(~ce.lpf(sig, lo, 1.85), lo, 0.765 * res.(down));
		sig = XFade2.ar(sig, wet, (down * 40).clip(0, 1) * 2 - 1);
		wet = ~ce.hpf(~ce.hpf(sig, hi, 1.85), hi, 0.765 * res.(up));
		sig = XFade2.ar(sig, wet, (up * 40).clip(0, 1) * 2 - 1)
	};
	ReplaceOut.ar(bus, sig);
}) };
~ce.defs[\ce_drumBus] = (bytes: { |self| if(~ce.hasPlugin("CeSvf")) { ~ce.pluginBytes(~ce.drumBusDef(true), "CeSvf") } { ~ce.drumBusDef(false).asBytes } });
)
