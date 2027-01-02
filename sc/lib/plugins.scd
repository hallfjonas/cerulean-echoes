// The plugins of ../plugins/ (README there): the language has no classes for them, and adding some would need an installation on
// every computer. So a SynthDef is written with ~ce.pluginUGen, a plain MultiOutUGen, and ~ce.pluginBytes puts the plugin's name in
// its place in the finished bytes. One plugin UGen per SynthDef. (kick808ring.scd does it in its own way.)
(
~ce.pluginUGen = { |self, numOutputs, inputs| MultiOutUGen.new1(\audio, *inputs).initOutputs(numOutputs, \audio) };
~ce.pluginBytes = { |self, def, plugin| var bytes = def.asBytes, name = "MultiOutUGen".ascii, mine = plugin.ascii, at;
	at = (0..bytes.size - name.size - 1).select { |i| (bytes[i] == name.size) and: { name.every { |c, k| bytes[i + 1 + k] == c } } };
	if(at.size != 1) { Error("%: its place found % times in the SynthDef, not once".format(plugin, at.size)).throw };
	(bytes.keep(at[0]) ++ Int8Array[mine.size] ++ Int8Array.newFrom(mine) ++ bytes.drop(at[0] + 1 + name.size)).as(Int8Array) };
// Does the server have it? file: its name in ../plugins (path.scd there tried to load them all)
~ce.hasPlugin = { |self, file| "CE_NO_PLUGINS".getenv.isNil and: {
	File.exists(self.root +/+ "plugins" +/+ file ++ Platform.case(\osx, { ".scx" }, \linux, { ".so" }, { ".none" })) } };
)
