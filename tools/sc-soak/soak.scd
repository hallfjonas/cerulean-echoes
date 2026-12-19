// Soak test, SuperCollider side. tools/sc-soak/soak.mjs starts it as the player starts the engine:
//   sclang tools/sc-soak/soak.scd <OSC port of the driver> <server port>
// It loads sc/engine.scd unchanged (same arguments, CE_SC_MUTE=1: the master plays into a private bus), so the driver
// talks to the engine exactly as the player's server does (/ce/load, /ce/cc, /ce/swap, /ce/pause, …). On top it adds
// watchers that never touch the sound:
//   - a monitor synth at the tail of the master group (added again after every load): CheckBadValues on the master's
//     input (before Sanitize) and on its output, 4 times a second; the first NaN / inf of a track prints `SOAK nan`
//   - the server's status (avg / peak CPU, synth count) once a second, whether the server still runs and whether it
//     answers (`unresponsive`: serverRunning stays true while a hung server misses its status pings)
//   - how late the language's 0.25 s tick comes (a busy language = late bundles = timing glitches)
// and three messages from the driver:
//   /soak/reset <track>   start the counters for a track
//   /soak/report          print `SOAK track k=v …` with the counters
//   /soak/bpm <bpm>       a live tempo change as the BPM knob of 019 makes it (~ce.liveBpm), on any stem track
// Everything the driver needs comes as lines starting with `SOAK ` on stdout, next to the server's own messages.
(
var root = thisProcess.nowExecutingPath.dirname.dirname.dirname;
var st, reset, lastCe, monSent = false, startMon, wasRunning = false, wasUnresponsive = false, server, line;
line = { |kind, text| ("SOAK " ++ kind ++ " " ++ text).postln };
reset = { |name|
	st = (name: name, windows: 0, badPre: 0, badPost: 0, denorm: 0, peakPre: 0, peakPost: 0, cpuPeak: 0, cpuAvgSum: 0,
		cpuN: 0, synthsStart: -1, synthsMax: 0, synthsEnd: 0, stallMax: 0, monitors: 0,
		// the synth count of the load is read 2 s after the reset: the status poll (every 0.7 s) has caught up by then
		startAt: Main.elapsedTime + 2)
};
reset.("boot");

(root +/+ "sc/engine.scd").load;
server = Server.default;   // the engine's own server (ceEngine)

// the monitor: bad values (1 = NaN, 2 = inf; 3 = denormal, counted apart) and the peak, per quarter second
startMon = { |ce|
	Routine {
		if(monSent.not) {
			SynthDef(\ce_soakMon, { |pre, post|
				var tick = Impulse.ar(4), rst = Delay1.ar(tick);
				var a = In.ar(pre, 2), b = In.ar(post, 2);
				var ca = CheckBadValues.ar(a, 0, 0), cb = CheckBadValues.ar(b, 0, 0);
				var bad = { |c| c.collect { |x| (x > 0) * (x < 3) }.sum };
				var den = { |c| c.collect { |x| x > 2 }.sum };
				var peak = { |x| RunningMax.ar(Sanitize.ar(x).abs.reduce(\max), rst) };
				SendReply.ar(tick, '/soak/mon', [RunningMax.ar(bad.(ca), rst), RunningMax.ar(den.(ca), rst), peak.(a),
					RunningMax.ar(bad.(cb), rst), peak.(b)]);
			}).add;
			monSent = true;
		};
		server.sync;
		// tail of the master group: after the strips and effects wrote masterIn, after ce_master wrote mainOut
		server.sendMsg('/s_new', \ce_soakMon, -1, 1, ce.groups[\master], \pre, ce.masterIn, \post, ce.mainOut ? 0);
		st.monitors = st.monitors + 1;
	}.play(SystemClock)   // not the track's clock: a load stops it
};

OSCdef(\soak_mon, { |msg|
	var v = msg.drop(3);
	st.windows = st.windows + 1;
	if(v[0] > 0) { st.badPre = st.badPre + 1; if(st.badPre == 1) { line.("nan", "% pre-master".format(st.name)) } };
	if(v[3] > 0) { st.badPost = st.badPost + 1; if(st.badPost == 1) { line.("nan", "% master-out".format(st.name)) } };
	if(v[1] > 0) { st.denorm = st.denorm + 1 };
	st.peakPre = max(st.peakPre, v[2]);
	st.peakPost = max(st.peakPost, v[4]);
}, '/soak/mon').permanent_(true);

OSCdef(\soak_reset, { |msg| reset.(msg[1].asString) }, '/soak/reset').permanent_(true);
OSCdef(\soak_report, {
	line.("track", "name=% windows=% badPre=% badPost=% denorm=% peakPre=% peakPost=% cpuPeak=% cpuAvg=% synthsStart=% synthsMax=% synthsEnd=% stallMax=% monitors=%".format(
		st.name, st.windows, st.badPre, st.badPost, st.denorm, st.peakPre.round(0.001), st.peakPost.round(0.001),
		st.cpuPeak.round(0.1), (st.cpuAvgSum / st.cpuN.max(1)).round(0.1), st.synthsStart, st.synthsMax, st.synthsEnd,
		st.stallMax.round(0.001), st.monitors))
}, '/soak/report').permanent_(true);
OSCdef(\soak_bpm, { |msg|
	var bpm = msg[1].asFloat;
	~ce !? { |c| {
		c.liveBpm(c.track, bpm, { |m| server.sendMsg(*m) });
		line.("bpm", bpm.asString)
	}.try { |e| line.("bpmerror", e.errorString) } }
}, '/soak/bpm').permanent_(true);

// the watchers: 4 ticks a second on the SystemClock (not the track's clock, which a load replaces)
Routine {
	var last = Main.elapsedTime, n = 0;
	loop {
		var now;
		0.25.wait;
		now = Main.elapsedTime;
		st.stallMax = max(st.stallMax, now - last - 0.25);
		last = now;
		n = n + 1;
		// a track that finished loading (lib/ce.scd sets ~ce early; the player is set once the patterns run)
		if(~ce.notNil and: { ~ce !== lastCe } and: { ~ce[\player].notNil } and: { ~ce[\groups].notNil }) {
			lastCe = ~ce;
			startMon.(~ce);
		};
		if(server.serverRunning) { wasRunning = true } {
			if(wasRunning) { wasRunning = false; line.("serverdown", "the server stopped running") } };
		if((server.unresponsive ? false) != wasUnresponsive) {
			wasUnresponsive = server.unresponsive ? false;
			if(wasUnresponsive) { line.("unresponsive", "the server misses its status pings") } { line.("responsive", "the server answers again") } };
		if(server.serverRunning and: { n % 4 == 0 }) {
			st.cpuPeak = max(st.cpuPeak, server.peakCPU ? 0);
			st.cpuAvgSum = st.cpuAvgSum + (server.avgCPU ? 0);
			st.cpuN = st.cpuN + 1;
			if(st.synthsStart < 0 and: { Main.elapsedTime >= st.startAt }) { st.synthsStart = server.numSynths };
			st.synthsMax = max(st.synthsMax, server.numSynths);
			st.synthsEnd = server.numSynths;
		};
	}
}.play(SystemClock);
line.("hello", "soak watchers ready");
)
