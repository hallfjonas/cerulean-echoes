// The echo alone, offline: a steady low sine (110 Hz, both channels) into one orbit echo (ce_delay, sc/lib/mixer.scd),
// whose time follows a scenario's BPM knob like 019's (sc/lib/stemtrack.scd liveBpm: time = 0.75 beat at the new
// BPM, one n_set per knob message). Writes only the echo (no dry sine): a clean echo of a sine has no high end, so
// every burst above ~6 kHz is a click (tools/sc-port/crackle-scan.mjs counts them). For the BPM crackle (PR #212).
// usage: sclang crackle-clean.scd <scenario.json> <out-prefix> [<repo root, default this file's>]
//   scenario: tools/sc-port/scenarios/019-bpm-sweep.json (bpm, cycles, feedback, events with cc 36)
// Writes <out-prefix>.wav (48 kHz float stereo).
(
OSCFunc.trace(false);
{
var args = thisProcess.argv, root = args[2] ? thisProcess.nowExecutingPath.dirname.dirname.dirname;
var scen = File.readAllString(args[0]).parseJSON, prefix = args[1];
var num = { |x| if(x.isString) { x.asFloat } { x } };
var ce, bpm0, bar, cycles, fb, time0, sine, score, bus = 16, delayNode = 1001;
ce = (root +/+ "sc/lib/ce.scd").load;
ce.quiet = true;
bpm0 = num.(scen["bpm"] ? 134); bar = 240 / bpm0; cycles = num.(scen["cycles"] ? 8);
fb = num.(scen["feedback"] ? 0.45); time0 = 0.75 * 60 / bpm0;
// fades in over half a second, so the start itself is no click
sine = SynthDef(\crackle_sine, { |out, freq = 110, amp = 0.25|
	Out.ar(out, (SinOsc.ar(freq) * amp * Line.kr(0, 1, 0.5)).dup) });
score = [];
// the BPM knob (CC 36): BPM = round(base + (v − 0.5) × 40), as 019's frame; liveBpm sends on every knob message
(scen["events"] ? []).do { |e| if(num.(e["cc"]) == 36) {
	var bpm = (bpm0 + ((num.(e["v"]) - 0.5) * 40)).round;
	score = score.add([num.(e["t"]) * bar, [\n_set, delayNode, \time, time0 * bpm0 / bpm]]) } };
// the set-up in one bundle at time 0 (in order), then the knob moves in time order
score = Score([[0, [\d_recv, ce.defs[\ce_delay].asBytes], [\d_recv, sine.asBytes],
	[\s_new, \crackle_sine, 1000, 0, 0, \out, bus],
	[\s_new, \ce_delay, delayNode, 3, 1000, \in, bus, \out, 0, \time, time0, \feedback, fb]]]
	++ score.sort { |a, b| a[0] <= b[0] } ++ [[cycles * bar + 2.5, [\c_set, 0, 0]]]);
score.recordNRT(prefix ++ ".nrt.osc", prefix ++ ".wav", sampleRate: 48000, headerFormat: "WAV", sampleFormat: "float",
	options: ServerOptions.new.numOutputBusChannels_(2).sampleRate_(48000).memSize_(65536),
	duration: cycles * bar + 2, action: { File.delete(prefix ++ ".nrt.osc"); "rendered %".format(prefix).postln; 0.exit });
}.try { |err| err.reportError; "RENDER ERROR".postln; 1.exit };
)
