// JPverb (Julian Parker, sc3-plugins; ../plugins/CeJPverb): an algorithmic reverb in the manner of old Lexicon and Alesis units. An
// orbit of a track asks for it with jp: (t60: seconds, db: level), setup.scd; without the plugin its ir plays.
(
~ce.jpverbBytes = { |self| self.pluginBytes(SynthDef(\ce_reverb_jp, { |in, out, t60 = 1.2, damp = 0.2, gain = 1, pre = 0.02, lowCut = 0|
	var sig = DelayN.ar(~ce.fxHp(In.ar(in, 2), lowCut), 0.1, pre.clip(0, 0.1));
	// in1, in2, damp, early diffusion, high band (Hz, its share of t60), low band (Hz, share), modulation (depth, Hz), mid share, size, t60
	Out.ar(out, ~ce.pluginUGen(2, [sig[0], sig[1], damp, 0.707, 3000, 0.7, 500, 0.8, 0.1, 2, 1, 1, t60]) * gain);
}), "CeJPverbRaw") };
~ce.jpverbPlugin = { |self| self.hasPlugin("CeJPverb") };
)
