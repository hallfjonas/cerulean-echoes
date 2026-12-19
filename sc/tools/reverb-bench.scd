// Reverb bench for the track option reverb (sc/lib/setup.scd, mixer.scd), offline (NRT), on the four rooms of 019
// (019-lsd-opus-frame.scd, orbits 1-4: sizes 1.6, 4, 2.6, 6.5). Per reverb and room:
//   <dir>/<kind>-imp-<size>.wav     an impulse into the orbit, 14 s: the room's impulse response (tail length, onset)
//   <dir>/<kind>-noise-<size>.wav   3 s of pink noise into the orbit, 12 s: the wet level (loudness)
// and per reverb the CPU: eight returns (the four rooms twice) fed with pink noise for 30 s, rendered twice; prints
// "CPU <kind> <run> <seconds>" (wall time of scsynth's render, one core, as fast as it can). Kind "none" = the same
// noise sources without a reverb (the baseline to subtract). Prints "KIND <asked> <got>" (got = ir: the plugin is
// missing, the convolution played) and the scsynth output (PartConv / memory errors show there).
// Same SynthDefs and arguments as a track gets: each score is made by ~ce.prepare from a track with no stems.
// A kind given as <kind>=<dB>,<dB>,<dB>,<dB> (one gain per room, reverbGain) renders only the pink noise, with those
// gains: <dir>/<kind>-check-<size>.wav, to check a level match room by room.
// The bench renders get no reverbGain unless given: 0 dB, not the room trims of ~ce.reverbTrim (the raw level).
// usage: sclang sc/tools/reverb-bench.scd <out dir> <kind> …   (kinds: none ir jp nh); tools/sc-port/reverb-ab.mjs
(
var here = thisProcess.nowExecutingPath.dirname, args = thisProcess.argv;
var dir = args[0], kinds = args.drop(1);
var ce = (here.dirname +/+ "lib/ce.scd").load;
var sizes = ["1.6", "4", "2.6", "6.5"];
// 256 MB real-time memory (the player has 64 MB): eight JPverbs must not run out here, the track render shows the
// player's case
var opts = ServerOptions.new.numOutputBusChannels_(2).sampleRate_(48000).memSize_(262144).numWireBufs_(256);
var srcDefs = [
	// one sample at 1 on both channels (Impulse at 0 Hz fires once, at the start)
	SynthDef(\rb_imp, { |out| Out.ar(out, Impulse.ar(0) ! 2); Line.kr(0, 1, 0.1, doneAction: 2) }),
	// pink noise, a different stream per channel, dur seconds
	SynthDef(\rb_noise, { |out, dur = 3, amp = 0.1|
		var env = EnvGen.kr(Env([0, 1, 1, 0], [0.01, dur, 0.01]), doneAction: 2);
		Out.ar(out, [PinkNoise.ar(amp), PinkNoise.ar(amp)] * env) })];
// one NRT render: the track's returns for `rooms` (sizes), a source per room; answers [wall seconds, reverb played]
var render = { |kind, rooms, src, srcArgs, dur, path, gainDb = 0|
	var orbits = (), track, msgs, cond = Condition(false), t0, score, got, outs;
	rooms.do { |size, i| orbits[i + 1] = (ir: "ir/orbit-" ++ size ++ ".wav") };
	track = (name: "reverb-bench", bpm: 120, stems: [], global: (fog: 20, thin: 12, tension: 11),
		orbits: if(kind == "none") { () } { orbits }, reverb: if(kind == "none") { "ir" } { kind }, reverbGain: gainDb);
	msgs = srcDefs.collect { |d| [\d_recv, d.asBytes] } ++ ce.prepare(ScoreStreamPlayer.new, track);
	got = if(kind == "none") { "none" } { ce.reverb.asString };
	// sources at the head of the source group (before the returns), one per room; "none": into the master input
	outs = if(kind == "none") { rooms.collect { ce.masterIn } } { rooms.collect { |s, i| ce.orbitBus[i + 1] } };
	outs.do { |bus| msgs = msgs.add([\s_new, src, -1, 0, ce.groups.src, \out, bus] ++ srcArgs) };
	score = Score(ce.clumpMsgs(msgs).collect { |c| [0.0] ++ c } ++ [[dur, [\c_set, 0, 0]]]);
	t0 = Main.elapsedTime;
	score.recordNRT(path ++ ".osc", path ++ ".wav", sampleRate: 48000, headerFormat: "WAV", sampleFormat: "float",
		options: opts, duration: dur, action: { cond.test = true; cond.signal });
	cond.wait;
	File.delete(path ++ ".osc");
	[Main.elapsedTime - t0, got]
};
ce.quiet = true; ce.trimDb = 0; ce.limit = 0; ce.safety = 0;   // the bare returns: no limiter, no club safety
SystemClock.sched(1500, { "BENCH TIMEOUT".postln; 1.exit });
Routine {
	{
		kinds.do { |spec|
			var got, kind = spec.split($=)[0], gains = spec.split($=)[1];
			if(gains.notNil) {
				gains = gains.split($,).collect(_.asFloat);
				sizes.do { |size, i|
					"BEGIN % check %".format(kind, size).postln;
					got = render.(kind, [size], \rb_noise, [\dur, 3], 12, dir +/+ kind ++ "-check-" ++ size, gains[i])[1];
				};
				"CHECKED % %".format(kind, got).postln;
			} {
			if(kind != "none") {
				sizes.do { |size|
					var p = dir +/+ kind ++ "-imp-" ++ size;
					"BEGIN % imp %".format(kind, size).postln;
					got = render.(kind, [size], \rb_imp, [], 14, p)[1];
					"BEGIN % noise %".format(kind, size).postln;
					render.(kind, [size], \rb_noise, [\dur, 3], 12, dir +/+ kind ++ "-noise-" ++ size);
				};
				"KIND % %".format(kind, got).postln;
			};
			2.do { |run|
				var p = dir +/+ kind ++ "-cpu-" ++ run, r;
				"BEGIN % cpu %".format(kind, run).postln;
				r = render.(kind, sizes ++ sizes, \rb_noise, [\dur, 30], 30.5, p);
				File.delete(p ++ ".wav");
				"CPU % % % %".format(kind, run, r[0].round(0.001), 30.5).postln;
			};
			};
		};
		"BENCH DONE".postln;
		0.exit;
	}.try { |err| err.reportError; "BENCH ERROR".postln; 1.exit };
}.play(AppClock);
)
