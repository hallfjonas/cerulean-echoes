// Offline render of synth one-shots, to compare synthesis with samples (tools/sound-compare/compare.py).
// usage: sclang tools/sound-compare/render-oneshots.scd <defs.scd> <jobs.json> <out-dir>
//   defs.scd   a file that returns an Array of SynthDefs as its last expression (or adds them with .add).
//              Each SynthDef writes to its `out` argument (mono or stereo) and frees itself (doneAction: 2).
//   jobs.json  [ { "name": "kick-short", "def": "cmpKick909", "dur": 1.2, "args": { "decay": 0.25 } }, … ]
//              name = output file name, def = SynthDef name, dur = seconds to render (default 2), args = controls.
// Writes <out-dir>/<name>.wav (48 kHz, 32-bit float, 2 channels) per job, prints "rendered <n>" and exits 0.
// Non-real-time: nothing is played, no audio device is needed.
(
var argv = thisProcess.argv, defsFile, jobs, outDir, result, defs = (), num;
SystemClock.sched(600, { "FAIL timeout after 600 s".postln; 1.exit });
if(argv.size < 3) { "usage: sclang render-oneshots.scd <defs.scd> <jobs.json> <out-dir>".postln; 1.exit };
defsFile = argv[0]; jobs = File.readAllString(argv[1]).parseJSON; outDir = argv[2];
num = { |x| if(x.isString) { x.asFloat } { x } };
File.mkdir(outDir);

// the SynthDefs: returned as an Array, or added to the global library by the file
result = defsFile.load;
if(result.isKindOf(SynthDef)) { result = [result] };
if(result.isArray) { result.do { |d| if(d.isKindOf(SynthDef)) { defs[d.name.asSymbol] = d } } };
SynthDescLib.global.synthDescs.keysValuesDo { |k, desc| if(defs[k].isNil and: { desc.def.notNil }) { defs[k] = desc.def } };

Routine {
	var n = 0;
	jobs.do { |job|
		var name = job["name"], def = defs[job["def"].asSymbol], dur = num.(job["dur"] ? 2), cond = Condition(false);
		var ctl = [], score, opts, path = outDir +/+ name ++ ".wav";
		if(def.isNil) { "FAIL unknown SynthDef % in job %".format(job["def"], name).postln; 1.exit };
		(job["args"] ? ()).keysValuesDo { |k, v| ctl = ctl ++ [k.asSymbol, num.(v)] };
		score = [
			[0.0, ['/d_recv', def.asBytes]],
			[0.0, ['/s_new', def.name, 1000, 0, 0, \out, 0] ++ ctl],
			[dur, ['/c_set', 0, 0]]   // marks the end of the score
		];
		opts = ServerOptions.new.numOutputBusChannels_(2).numInputBusChannels_(0).sampleRate_(48000);
		Score.recordNRT(score, outDir +/+ name ++ ".osc", path, nil, 48000, "WAV", "float", opts,
			action: { cond.test = true; cond.signal });
		cond.wait;
		File.delete(outDir +/+ name ++ ".osc");
		if(File.exists(path).not) { "FAIL no output for %".format(name).postln; 1.exit };
		"wrote %".format(path).postln;
		n = n + 1;
	};
	"rendered %".format(n).postln;
	0.exit;
}.play(AppClock);
)
