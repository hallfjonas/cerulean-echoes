// JPverb (Julian Parker, sc3-plugins; ../plugins/CeJPverb): an algorithmic reverb in the manner of old Lexicon and Alesis units. An
// orbit of a track asks for it with jp: (t60: seconds, db: level), setup.scd; without the plugin its ir plays.
//
// The language has no class for the plugin, and adding one would need an installation on every computer. So the SynthDef is
// written with a plain MultiOutUGen and the plugin's name is put in its place in the finished bytes (as kick808ring.scd).
(
~ce.jpverbBytes = { |self| var bytes, name = "MultiOutUGen".ascii, mine = "CeJPverbRaw".ascii, at;
	bytes = SynthDef(\ce_reverb_jp, { |in, out, t60 = 1.2, damp = 0.2, gain = 1, pre = 0.02, lowCut = 0|
		var sig = DelayN.ar(~ce.fxHp(In.ar(in, 2), lowCut), 0.1, pre.clip(0, 0.1)), wet;
		// in1, in2, damp, early diffusion, high band (Hz, its share of t60), low band (Hz, share), modulation (depth, Hz), mid share, size, t60
		wet = MultiOutUGen.new1(\audio, sig[0], sig[1], damp, 0.707, 3000, 0.7, 500, 0.8, 0.1, 2, 1, 1, t60).initOutputs(2, \audio);
		Out.ar(out, wet * gain);
	}).asBytes;
	at = (0..bytes.size - name.size - 1).select { |i| (bytes[i] == name.size) and: { name.every { |c, k| bytes[i + 1 + k] == c } } };
	if(at.size != 1) { Error("JPverb: its place found % times in the SynthDef, not once".format(at.size)).throw };
	(bytes.keep(at[0]) ++ Int8Array[mine.size] ++ Int8Array.newFrom(mine) ++ bytes.drop(at[0] + 1 + name.size)).as(Int8Array) };
// Does the server have the plugin? (../plugins/path.scd tried it)
~ce.jpverbPlugin = { |self| "CE_NO_PLUGINS".getenv.isNil and: { File.exists(self.root +/+ "plugins/CeJPverb" ++ Platform.case(\osx, { ".scx" }, \linux, { ".so" }, { ".none" })) } };
)
