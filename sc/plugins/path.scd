// The server loads the plugins in this folder too. Evaluated before the server boots (ce.scd, engine.scd). A plugin that does not
// fit this computer can take the whole server down at its start, so a server without sound loads them once first (about 0.2 s);
// if that fails they are left out, and the drum machine plays its older 808 kick and the older reverb.
(
var here = thisProcess.nowExecutingPath.dirname, now = "SC_PLUGIN_PATH".getenv ? "", file, out;
if(now.split($:).includesEqual(here).not and: { "CE_NO_PLUGINS".getenv.isNil }) {
	file = Platform.defaultTempDir +/+ "ce-plugins-" ++ thisProcess.pid;
	Score([[0, [\c_set, 0, 0]], [0.01, [\c_set, 0, 0]]]).writeOSCFile(file ++ ".osc");
	out = ("SC_PLUGIN_PATH=" ++ here.shellQuote + Server.program.replace("exec ", "") + "-N" + (file ++ ".osc").shellQuote + "_"
		+ (file ++ ".wav").shellQuote + "48000 WAV int16 -o 1 2>&1; echo exit=$?").unixCmdGetStdOut;
	[".osc", ".wav"].do { |e| File.delete(file ++ e) };
	if(out.contains("exit=0") and: { out.contains("Ce808").not and: { out.contains("rror").not } }) {
		"SC_PLUGIN_PATH".setenv(if(now.isEmpty) { here } { now ++ ":" ++ here })
	} {
		"CE_NO_PLUGINS".setenv("1");
		("the plugins in sc/plugins do not load here, the older 808 kick and reverb play: " ++ out.split($\n).select { |l| l.contains("ERROR") or: { l.contains("exit=") } }.join(" ")).warn }
};
)
