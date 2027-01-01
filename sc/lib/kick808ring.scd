// The 808 kick of the drum machine: one drum that rings on. A hit (sounds/kick808Hit.scd) strikes it and nothing cuts it, so the
// next hit meets what is still ringing. The drum itself is the plugin Ce808 (../plugins/).
//
// The language has no class for the plugin, and adding one would need an installation on every computer. So the SynthDef is written
// with CombN, which has the same kinds of inputs (four) and output and a name of the same length, and the name is exchanged
// in the finished bytes. Therefore no other CombN may be used in it.
(
~ce.defs[\ce_kick808Ring] = (bytes: { |self| var bytes, name = "CombN".ascii, at;
	// bus: a one-sample pulse (the accent) from each hit; set: the hit's settings on control buses, there from the block of the hit on
	bytes = SynthDef(\ce_kick808Ring, { |in, set, out|
		var bright, pitch, decay, drive, hi, gain, punch, weight, hit = In.ar(in), sig, pre;
		#bright, pitch, decay, drive, hi, gain, punch, weight = In.kr(set, 8);
		drive = Lag.kr(drive, 0.005); pre = 1 + (9 * drive.squared);
		// the shape starts anew with every hit, also on what still rings
		sig = CombN.ar(hit, bright, pitch, decay) * 1.21 * Lag.ar(~ce.kickShape(Sweep.ar(hit > 0), punch, weight), 0.0005);
		// Drive, at about the same level (as sounds/kick808.scd)
		sig = XFade2.ar(DelayN.ar(sig, 0.002, ~ce.softClipDelay), ~ce.softClip(sig * pre) / (0.62 * pre).tanh * 0.62, (drive * 20).clip(0, 1) * 2 - 1);
		sig = ~ce.lpf(sig, Lag.kr(hi, 0.005).clip(80, 18000), ~ce.rq(1)) * Lag.kr(gain, 0.005);
		Out.ar(out, sig ! 2);
	}).asBytes;
	at = (0..bytes.size - name.size - 1).select { |i| (bytes[i] == 5) and: { name.every { |c, k| bytes[i + 1 + k] == c } } };
	if(at.size != 1) { Error("808 kick: CombN found % times in its SynthDef, not once".format(at.size)).throw };
	"Ce808".ascii.do { |c, k| bytes[at[0] + 1 + k] = c };
	bytes });

// Does the server have the plugin? (../plugins/path.scd tried it)
~ce.kick808Plugin = { |self| "CE_NO_PLUGINS".getenv.isNil and: { File.exists(self.root +/+ "plugins/Ce808" ++ Platform.case(\osx, { ".scx" }, \linux, { ".so" }, { ".none" })) } };
)
