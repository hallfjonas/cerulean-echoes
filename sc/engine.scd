// SuperCollider as the player's engine: boots once, then plays whatever track the player asks for.
// Started by the player's server (tools/trajectory/sc-link.mjs) as
// `sclang sc/engine.scd <port> <server port> [<output> [<audience mic input>]]` ("" = none), no IDE needed.
// Talks OSC with the player's server on UDP <port> (default 57131; not 57130, the port of live.scd's LC view bridge,
// so both can run), with the messages of the LC view (lib/ui.scd), plus:
//   player → SC: /ce/load <track file path> [slots] [cc <n> <v> … lk <n> <v> … press <cc> <count> …]
//                                             stop what plays, load that track, start it at bar 0; slots (a stem
//                                             track): JSON { "1:4": stem ref, … } in place of the file's; the CCs (0..1)
//                                             after cc / lk are set before the first note (a script's bar 0); each
//                                             button after press is pressed <count> times before the first note, so
//                                             its patterns and chapters are where a script started at a later bar has
//                                             put them
//                /ce/swap <slot> <stem ref>   that stem takes over the slot at the next bar (~ce.swapSlot)
//                /ce/act <kind> <args>        a page knob, mute, solo, reset or swap as the LC surface does it (ui.scd)
//                /ce/pause                    stop the patterns where they are (answer: /ce/snapshot, /ce/paused)
//                /ce/resume                   go on from there at the next beat (answer: /ce/resumed)
//                /ce/stop                     stop what plays; the next load starts the track as its file has it (the server keeps running)
//                /ce/quit                     stop and end sclang (the server quits with it); SC also ends by itself
//                                             once the player's process (CE_PLAYER_PID) is gone
//                /ce/menusense <x>            the Knob menus setting: knobs step through choices x times as fast
//                /ce/devices                  ask for the audio outputs (answer: /ce/devices)
//                /ce/device <name>            play through that output ("" = the system default): restarts the sound server on
//                                             the device (the player only asks while no track plays)
//                /ce/record start <wav path>  record the master output (bus 0, 2 channels, 16 bit, the server's own sample
//                                             rate) to that file with DiskOut; /ce/record stop closes it. With an
//                                             audience mic: master + mic, through a limiter (see micSignal below)
//                /ce/inputs                   ask for the audio inputs (answer: /ce/inputs)
//                /ce/mic <name>               the audience mic: that input ("" = none) goes into the recording, to the
//                                             output only with monitor; restarts the sound server (the player only asks
//                                             while no track plays)
//                /ce/micgain <dB>             the audience mic's level in the recording, at once
//                /ce/micmix <mute> <solo> <monitor>  1/0, at once; mute and solo the recording only: mute = no
//                                             mic in it, solo = only the mic; monitor = the mic to the output too
//   SC → player: /ce/ready                    booted, waiting for a track
//                /ce/loaded <name>            the track plays (bar 0 starts now)
//                /ce/snapshot <json> <same>   the state to keep: { slots, start } (lib/pause.scd), on pause and again whenever it
//                                             changes while paused; <same> 1 = it is the state the track loaded with
//                /ce/paused, /ce/resumed      the answers to /ce/pause and /ce/resume
//                /ce/stopped                  nothing plays
//                /ce/devices <current> <name> …  the output in use ("" = the system default), then every output
//                /ce/device <name>            the sound server runs on that output (answer to /ce/device)
//                /ce/deviceError <name> <text> <in use>  that output could not be opened: <in use> plays (the one
//                                             before, else "" = the system default; none at all: sclang ends after it)
//                /ce/error <text>             a load failed
//                /ce/recording <path> <rate>  the recording runs (answer to /ce/record start)
//                /ce/recorded <path>          the WAV is closed (stop, a load, /ce/stop, /ce/quit all end a recording)
//                /ce/recerror <text>          a recording could not start
//                /ce/inputs <current> <name> …  the audience mic ("" = none), then every input
//                /ce/mic <name>               the sound server runs with that audience mic (answer to /ce/mic)
//                /ce/micError <name> <text>   that input could not be opened: no audience mic
//                /ce/michowl <Hz> <notches> <off>  the feedback guard notched a howl at <Hz> (<notches> in use);
//                                             <off> 1 = it could not and switched the monitor off
//                /ce/miclevel <peak>          the audience mic's peak 0..1 after its level, 10 times a second
//                                             (while a mic is on)
//                /ce/swapped <slot> <ref>     the swap waits for the next bar line
//                /ce/swapReload <slot> <why>  the stem cannot take over while the track plays: load it with the stem
//                /ce/swapError <slot> <text>  the swap failed (nothing changed)
//                /ce/stemerror <slot> <stem> <text>  the column's code failed: it is silent, the others play on
// Controllers go straight to SC (MIDI), never through the player. Live play from the IDE stays sc/live.scd.
(
var here = thisProcess.nowExecutingPath.dirname, port = (thisProcess.argv[0] ? "57131").asInteger;
var serverPort = (thisProcess.argv[1] ? "57140").asInteger;
var faderMode = \pickup, mute = "CE_SC_MUTE".getenv == "1", toPlayer = NetAddr("127.0.0.1", port), stopTrack, loadTrack, setInit, current, currentSlots, playedPattern, pausedAt, sendSnapshot, pauseWatch, baselineJSON, recorder, recStart, recStop, addRecorder, outputs, bootOn, switchDevice;
var quitEngine, playerPid = "CE_PLAYER_PID".getenv, playerGone = false, menuSense = 1.3;
var micDevice, micGain = -20, micMeterNode = 2000000000, micSignal, micMeterStart, inputs, useInput, quietInput;
var switchMic, micMute = false, micSolo = false, micMonitor = false, micAmp, sendMicMix, micNotches = [], sendNotches;
// its own sound server on its own port: never the IDE's default server (localhost:57110), so the engine and a
// SuperCollider IDE session (live.scd) can run side by side without taking over each other's server
s = Server(\ceEngine, NetAddr("127.0.0.1", serverPort));
Server.default = s;
// the server settings of live.scd, except the input device and the sample rate: the device's own rate (asking for
// 48 kHz makes the server quit when the device offers 44.1 kHz, or 16 kHz for a Bluetooth headset in call mode);
// samples and reverbs follow the rate, the warning below says when it is too low
s.options.sampleRate = nil;
s.options.outDevice = thisProcess.argv[2] !? { |device| if(device.asString.isEmpty) { nil } { device.asString } };
// Without an audience mic no microphone is opened: a Bluetooth headset (MOMENTUM 4 …) whose mic is opened switches
// to call mode, 16 kHz, and everything sounds dull. live.scd pins the built-in mic; started headless, that can wait
// for a microphone permission. So the input is an output-only built-in device (the speakers): nothing to record, no
// mic, no permission. Fallback: the built-in mic, as in live.scd.
quietInput = {
	{
		ServerOptions.outDevices.detect { |d| d.containsi("MacBook") or: { d.containsi("Built-in") } or: { d.containsi("Speakers") } }
			?? { ServerOptions.inDevices.detect { |d| d.containsi("MacBook") or: { d.containsi("Built-in") } } }
	}.try { nil }
};
inputs = { { ServerOptions.inDevices }.try { [] } };
// the audience mic (argv[3], the player's Settings): its input is opened, 2 input channels; nil = the quiet input above
useInput = { |device|
	micDevice = device;
	s.options.numInputBusChannels = if(device.isNil) { 0 } { 2 };
	s.options.inDevice = device ?? { quietInput.value };
};
useInput.(thisProcess.argv[3] !? { |device|
	device = device.asString;
	case
	{ device.isEmpty } { nil }
	{ inputs.value.includesEqual(device) } { device }
	{ "audience mic '%' not found: no mic".format(device).warn; nil }
});
s.options.hardwareBufferSize = 128;
s.options.memSize = 65536;
s.options.numWireBufs = 256;
s.options.maxNodes = 4096;
s.options.numBuffers = 2048;
s.latency = 0.2;

// Recording of the master output: a DiskOut synth at the tail of the root group reads bus 0 into a 2-channel buffer
// that streams to a 16-bit WAV. Ended by /ce/record stop and by everything that frees the nodes (a load, /ce/stop,
// /ce/quit), so the file is always closed properly. Every end is answered with /ce/recorded <path>.
// With an audience mic (the room: cheers, claps, the crowd) the recording is master + mic: the mic's inputs summed to
// mono in the middle, high-passed at 200 Hz (the room's boom and the PA's own kick, which reach the mic late and would
// smear the kick), at its level (micGain dB); the sum through a limiter at -1 dBFS (the mic adds to a master that may
// already reach full scale). The meter (/ce/miclevel) runs on its own node while the mic is on, also between
// recordings, to set the level. Mute and solo (the player's mic strip) act on the recording only: mute = amp 0, solo =
// music 0; the meter follows amp. Monitor (off by default: on speakers the mic can howl) adds the mic to the output
// from the meter's node, at its level and mute, through the feedback guard's notches; that node is kept after the
// recorder (moved to the tail of the root group when a recording starts), so the recording has the mic once, not twice.
micSignal = { |amp| HPF.ar(Mix(SoundIn.ar([0, 1])), 200) * Lag.kr(amp, 0.1) };
micAmp = { if(micMute) { 0 } { micGain.dbamp } };
addRecorder = {
	SynthDef(\ceRecord, { |buf| DiskOut.ar(buf, In.ar(0, 2)) }).add;
	SynthDef(\ceRecordMic, { |buf, amp = 0.5, music = 1|
		DiskOut.ar(buf, Limiter.ar(In.ar(0, 2) * Lag.kr(music, 0.1) + micSignal.(amp), -1.dbamp, 0.01))
	}).add;
	SynthDef(\ceMicMeter, { |amp = 0.5, monitor = 0|
		var tick = Impulse.kr(10), mic = micSignal.(amp), heard, pitch, level, rest, howl, duck;
		var freqs = \nf.kr(1000 ! 6), dbs = \ndb.kr(0 ! 6);
		SendReply.kr(tick, '/ce/miclvl', Peak.kr(mic, Delay1.kr(tick)));
		// feedback guard: the monitor passes 6 notches (narrow cuts, 1/7 octave; 0 dB = none) the language sets where
		// the monitor howled. A howl is loud (above -30 dBFS after the level), one frequency (a narrow cut at the tracked
		// pitch removes over 60% of the level: not crowd noise, claps or music) and lasts (about 0.25 s; the first 0.5 s
		// after a start are skipped). While it lasts the monitor dips by 12 dB and SC hears /ce/howl <Hz> twice a second.
		heard = freqs.inject(mic, { |sig, freq, i| BPeakEQ.ar(sig, freq, 0.1, dbs[i]) });
		pitch = Pitch.kr(heard, 1000, 150, 10000, 100, 16, 7, 0.01, 0.5, 1, 0)[0];
		level = Amplitude.kr(heard, 0.01, 0.2);
		rest = Amplitude.kr(BRF.ar(heard, pitch.clip(150, 10000), 0.1), 0.01, 0.2);
		howl = LagUD.kr((rest / level.max(1e-6) < 0.4) * (level > -30.dbamp) * (monitor > 0) * (Line.kr(0, 1, 0.5) >= 1),
			1, 0.1) > 0.8;
		SendReply.kr(howl * Impulse.kr(2), '/ce/howl', pitch);
		duck = LagUD.kr(howl, 0.005, 0.3);
		Out.ar(0, Limiter.ar(heard * Lag.kr(monitor, 0.02) * (1 - (0.75 * duck)), -6.dbamp, 0.005) ! 2);
	}).add;
};
addRecorder.value;
// a fixed node far above the ids the allocator hands out: every load resets the allocator (s.newAllocators)
micMeterStart = {
	if(micDevice.notNil and: { s.serverRunning }) {
		s.sendMsg('/s_new', \ceMicMeter, micMeterNode, 1, 0, \amp, micAmp.value, \monitor, micMonitor.binaryValue);
		sendNotches.value;
	}
};
sendNotches = {
	var notches = micNotches ++ ((freq: 1000, db: 0) ! (6 - micNotches.size));
	if(micDevice.notNil) {
		s.sendMsg('/n_setn', micMeterNode, \nf, 6, *notches.collect(_.freq));
		s.sendMsg('/n_setn', micMeterNode, \ndb, 6, *notches.collect(_.db));
	}
};
sendMicMix = {
	if(micDevice.notNil) { s.sendMsg('/n_set', micMeterNode, \amp, micAmp.value, \monitor, micMonitor.binaryValue) };
	recorder !? { |r| if(r[\mic]) { s.sendMsg('/n_set', r[\node], \amp, micAmp.value, \music, micSolo.not.binaryValue) } };
};
OSCdef(\ce_host_miclvl, { |msg| toPlayer.sendMsg('/ce/miclevel', msg[3]) }, '/ce/miclvl').permanent_(true);
// A howl at <Hz>: a new notch there (-18 dB), or the notch near it (within 1/6 octave) 6 dB deeper; all 6 used, or the
// notch at -36 dB and it still howls: the monitor goes off (Mon off), as the last resort. The notches stay for this
// mic (a new mic starts without); the recording never has them.
OSCdef(\ce_host_howl, { |msg|
	var freq = msg[3], near;
	if(micMonitor and: { freq > 0 }) {
		near = micNotches.detect { |notch| (notch.freq / freq).log2.abs < (1 / 6) };
		case
		{ near.notNil and: { near.db > -36 } } { near.db = near.db - 6 }
		{ near.isNil and: { micNotches.size < 6 } } { micNotches = micNotches.add((freq: freq, db: -18)) }
		{ micMonitor = false; sendMicMix.value };
		sendNotches.value;
		"audience mic: feedback at % Hz, % notch(es)%".format(freq.round, micNotches.size,
			if(micMonitor) { "" } { ", monitor off" }).postln;
		toPlayer.sendMsg('/ce/michowl', freq, micNotches.size, micMonitor.not.binaryValue);
	}
}, '/ce/howl').permanent_(true);
recStop = {
	var r = recorder;
	recorder = nil;
	r !? {
		s.sendMsg('/n_free', r[\node]);
		r[\buf].close;
		r[\buf].free;
		~ce !? { |c| c.transport.recording = false; c.dawTransportLeds };
		{ s.sync; toPlayer.sendMsg('/ce/recorded', r[\path]) }.fork(SystemClock);   // not the default clock: a load clears it
	};
};
recStart = { |path|
	if(recorder.notNil) { toPlayer.sendMsg('/ce/recerror', "already recording") } {
		var buf = Buffer.alloc(s, 32768, 2);
		// set at once: a second start is refused
		recorder = (path: path, buf: buf, node: s.nextNodeID, mic: micDevice.notNil);
		{
			{
				s.sync;
				buf.write(path, "wav", "int16", 0, 0, true);
				s.sync;
				if(recorder[\mic]) {
					s.sendMsg('/s_new', \ceRecordMic, recorder[\node], 1, 0, \buf, buf.bufnum, \amp, micAmp.value,
						\music, micSolo.not.binaryValue)
				} { s.sendMsg('/s_new', \ceRecord, recorder[\node], 1, 0, \buf, buf.bufnum) };
				if(micDevice.notNil) { s.sendMsg('/n_order', 1, 0, micMeterNode) };
				toPlayer.sendMsg('/ce/recording', path, s.actualSampleRate.round.asInteger);
				~ce !? { |c| c.transport.recording = true; c.dawTransportLeds };
			}.try { |e|
				recorder = nil;
				toPlayer.sendMsg('/ce/recerror', e.errorString);
			};
		}.fork(SystemClock);
	};
};

// the clock keeps running (other code may still schedule on TempoClock.default); a load replaces it
stopTrack = {
	pauseWatch !? (_.stop);
	pauseWatch = nil;
	recStop.value;
	~ce !? { |ce| ce.player !? (_.stop); ce.player = nil; ce.stopUI };
	~ceClock !? { |c| c.clear };
	s.freeAll;
	micMeterStart.value;
};
// the values a load starts with: init = [cc, n, v, …, lk, n, v, …, press, cc, count, …, page, code, v, …, mute,
// slot, 1, …, solo, slot, 1, …] as /ce/load sends them (LC CCs, Launchkey CCs, button presses, page knobs as
// <slot><page><knob> = 1321, mutes and solos of slots as 13: they hold from the first note)
setInit = { |ce, init|
	var kind = \cc, i = 0, send = { |m| s.sendMsg(*m) };
	while { i < init.size } {
		if(init[i].isKindOf(Symbol) or: { init[i].isString }) { kind = init[i].asSymbol; i = i + 1 } {
			var n = init[i].asInteger;
			case
			{ kind == \press } { init[i + 1].asInteger.do { ce.setCC(n, 1, send); ce.setCC(n, 0, send) } }
			{ kind == \page } { ce.setPage(ce.pageIdOfCode(n), init[i + 1].asFloat, send) }
			{ [\mute, \solo].includes(kind) } { ce.mixPress(kind, ce.slotOfCode(n)); ce.mixApply(ce.track) }
			{ kind == \lk } { ce.setLkCC(n, init[i + 1].asFloat.clip(0, 1), send) }
			{ ce.setCC(n, init[i + 1].asFloat.clip(0, 1), send) };
			i = i + 2
		}
	}
};
loadTrack = { |path, slots, init|
	var old = ~ce, ce, track, pattern;
	current = path; currentSlots = slots; pausedAt = nil;
	stopTrack.value;
	s.sync;
	// a fresh core per track (latches, buttons, buses start clean); allocators from 0, so every load reuses the same
	// buffer and bus numbers instead of running out after a few switches
	s.newAllocators;
	ce = (here +/+ "lib/ce.scd").load;
	ce.trackFile = path;
	ce.uiAddr = toPlayer;
	ce.setFaderMode(faderMode);
	ce.menuSense = menuSense;
	// tests and agents' trial runs (CE_SC_MUTE=1): the master goes to a bus no speaker hears, so nothing plays beside
	// the user's own set (the groups sit at the tail of the root group, after Server.volume: muting that would not reach them)
	if(mute) { ce.mainOut = s.options.numAudioBusChannels - 2 };   // the last two buses: the allocators never get there
	if(mute) { ce.lcFeedback = false };   // and never sends to the user's Launch Controls
	// a Sample Designer project (sc/lab/samples/*.sample.json) plays as a track (lib/designer.scd)
	// a Stem Designer project (sc/lab/stems/*.stemlab.json) too (lib/stemlab.scd)
	track = case
	{ path.endsWith(".sample.json") } { (here +/+ "lib/designer.scd").load; ce.sampleProject(path) }
	{ path.endsWith(".stemlab.json") } { (here +/+ "lib/stemlab.scd").load; ce.stemLabProject(path) }
	{ ce.loadTrack(path, slots) };
	ce.sendInit(ce.prepare(s, track));
	// MIDI: keep the ports already connected (connecting twice would double every message)
	old !? { ce.midiPorts = old.midiPorts; ce.lcRaw = old.lcRaw; ce.lcOuts = old.lcOuts; ce.lcChan = old.lcChan;
		ce.lcDaw = old.lcDaw; ce.surfLoad;
		ce.control = old[\control];
		old.midiWatch !? (_.stop) };
	{ ce.connectMidi } .try { |e| "MIDI not available (%): the track plays, no controller".format(e.errorString).warn };
	// a new clock per load: bar 0 = now, as the player expects (scripts and takes count bars from the load)
	old = ~ceClock;
	~ceClock = TempoClock(track.bpm / 60).permanent_(true);
	TempoClock.default = ~ceClock;
	old !? { |c| c.stop };
	// build the track (latches, buttons, control hooks), then set the load's values, then the first note
	pattern = ce.patterns;
	playedPattern = pattern;
	track[\start] !? { |start| ce.applyStart(start, { |m| s.sendMsg(*m) }) };
	setInit.(ce, init ? []);
	ce.syncKnobs; ce.syncLkKnobs;   // every controller's knobs to this load's values (0, or a script's bar 0)
	ce.transport = (playing: true, recording: false);   // for the Play and Record LEDs (a load ends a recording)
	ce.repaint;     // LEDs, screen (this track's name and control names) and knobs of every LC in DAW mode
	ce.player = pattern.play(~ceClock, quant: 1);
	ce.startUI;
	~ce = ce;
	baselineJSON = ce.toJSON(ce.snapshot);
	toPlayer.sendMsg('/ce/loaded', track.name.asString);
	"▶ % — % BPM".format(track.name, track.bpm).postln;
};

OSCdef(\ce_host_load, { |msg|
	// [slots JSON] first if given (it starts with '{'), then the init values (cc … lk …)
	var path = msg[1].asString, rest = msg.drop(2), slots;
	if(rest.notEmpty and: { rest[0].asString.beginsWith("{") }) { slots = rest[0].asString; rest = rest.drop(1) };
	fork { { loadTrack.(path, slots, rest) }.try { |e| e.reportError; toPlayer.sendMsg('/ce/error', e.errorString) } }
}, '/ce/load').permanent_(true);
// the player's Faders setting (controls.scd, faderModes): kept here, so every load's fresh core starts with it
OSCdef(\ce_host_fadermode, { |msg| faderMode = msg[1].asSymbol; ~ce !? { |c| c.setFaderMode(faderMode) } }, '/ce/fadermode').permanent_(true);
// the Settings page's Control choice (lcxl3-keyboard.scd, controlSet) also while nothing plays: Stop frees the track's own
// act listener (ui.scd, stopUI), the core and its Launch Controls stay until the next load
OSCdef(\ce_host_control, { |msg|
	if(msg[1].asSymbol == \control) { ~ce !? { |c| { c.controlSet(msg[2].asSymbol) }.try { |e| e.reportError } } }
}, '/ce/act').permanent_(true);
// the player's Knob menus setting (controls.scd, menuSense), kept the same way
OSCdef(\ce_host_menusense, { |msg| menuSense = msg[1].asFloat.clip(0.5, 3); ~ce !? { |c| c.menuSense = menuSense } }, '/ce/menusense').permanent_(true);
OSCdef(\ce_host_record, { |msg|
	if(msg[1].asString == "start") { recStart.(msg[2].asString) } { recStop.value }
}, '/ce/record').permanent_(true);
OSCdef(\ce_host_swap, { |msg| var slot = msg[1].asSymbol, ref = msg[2].asString;
	fork { {
		var ce = ~ce ?? { Error("nothing plays").throw }, why = ce.swapProblem(slot, ref);
		if(why.notNil) { toPlayer.sendMsg('/ce/swapReload', slot, why) } {
			ce.swapSlot(slot, ref, { |m, done| ce.sendInit(m); done.value; toPlayer.sendMsg('/ce/swapped', slot, ref) }) }
	}.try { |e| e.reportError; toPlayer.sendMsg('/ce/swapError', slot, e.errorString) } }
}, '/ce/swap').permanent_(true);
// Pause: the state goes to the player (/ce/snapshot, again whenever it changes while paused: the controls stay live), the
// patterns stop where they are (sounding notes and the tails end by themselves); Play (/ce/resume) goes on at the next
// beat. Stop: everything ends and the next load starts the track as its file has it.
sendSnapshot = { |last|
	~ce !? { |c| var json = c.toJSON(c.snapshot);
		if(json != last) { toPlayer.sendMsg('/ce/snapshot', json, (json == baselineJSON).binaryValue) };
		json } };
OSCdef(\ce_host_pause, {
	~ce !? { |c| if(c.player.notNil and: { pausedAt.isNil }) {
		c.player.stop;
		c.player = nil;
		c.uiBeat !? (_.stop);
		pausedAt = ~ceClock.beats;
		c.transport.playing = false;
		c.dawTransportLeds;
		pauseWatch !? (_.stop);
		pauseWatch = Routine { var last; loop { last = sendSnapshot.(last); 0.5.wait } }.play(SystemClock);
		toPlayer.sendMsg('/ce/paused') } }
}, '/ce/pause').permanent_(true);
OSCdef(\ce_host_resume, {
	~ce !? { |c| if(pausedAt.notNil and: { playedPattern.notNil }) {
		var old = ~ceClock;
		pauseWatch !? (_.stop);
		pauseWatch = nil;
		~ceClock = TempoClock(c.track[\bpm] / 60, pausedAt.ceil);
		TempoClock.default = ~ceClock;
		old.stop;
		pausedAt = nil;
		c.transport.playing = true;
		c.dawTransportLeds;
		c.player = playedPattern.play(~ceClock, quant: 1);
		c.uiBeatStart;
		toPlayer.sendMsg('/ce/resumed') } }
}, '/ce/resume').permanent_(true);
OSCdef(\ce_host_stop, {
	pausedAt = nil;
	current = nil;
	stopTrack.value;
	~ce !? { |c| c.transport.playing = false; c.dawTransportLeds };
	toPlayer.sendMsg('/ce/stopped')
}, '/ce/stop').permanent_(true);
// A device only counts when the server boots: end what plays (and a recording), reboot on the device, play the same
// A device only counts when the server boots: end what plays (and a recording), reboot on the device. A device that
// cannot be opened: the one before, else the system default; the player is told once the server runs again. No output
// opens at all: sclang ends, the player starts it again with the next track.
// scsynth plays an output it does not know (unplugged since the list was read) on the system default without a word
// the outputs SC can name; none where it cannot list them (Linux: only the system default)
outputs = { { ServerOptions.outDevices }.try { [] } };
bootOn = { |device|
	if(device.notNil and: { outputs.value.includesEqual(device).not }) { false } {
		s.options.outDevice = device;
		s.boot;
		100.do { if(s.serverRunning.not) { 0.1.wait } };
		s.serverRunning.or {
			s.quit;
			0.5.wait;
			false
		}
	}
};
switchDevice = { |name|
	var answer = name ? "", tried = List[], candidates, index, inUse;
	candidates = [if(answer.isEmpty) { nil } { answer }, s.options.outDevice, nil];
	"output: switching to %".format(if(answer.isEmpty) { "the system default" } { answer }).postln;
	stopTrack.value;
	s.sync;
	s.quit;
	50.do { if(s.serverRunning) { 0.1.wait } };
	0.3.wait;
	index = candidates.detectIndex { |device| tried.includesEqual(device).not and: { tried.add(device); bootOn.(device) } };
	if(index.isNil) {
		toPlayer.sendMsg('/ce/deviceError', answer, "no output could be opened: SuperCollider stopped", "");
		"output: no output could be opened, ending".postln;
		1.exit;
	};
	inUse = candidates[index];
	addRecorder.value;
	s.sync;
	micMeterStart.value;
	if(index == 0) { toPlayer.sendMsg('/ce/device', answer) } {
		toPlayer.sendMsg('/ce/deviceError', answer, "cannot open this output: % plays".format(inUse ? "the system default"),
			inUse ? "")
	};
	"output: now %".format(s.options.outDevice ? "the system default").postln;
};
OSCdef(\ce_host_devices, {
	toPlayer.sendMsg('/ce/devices', s.options.outDevice ? "", *outputs.value);
}, '/ce/devices').permanent_(true);
OSCdef(\ce_host_device, { |msg|
	{ { switchDevice.(msg[1].asString) }.try { |e| e.reportError; toPlayer.sendMsg('/ce/deviceError', msg[1].asString, e.errorString) } }.fork(SystemClock)
}, '/ce/device').permanent_(true);
// The audience mic, like the output: the input only counts when the server boots. An input that cannot be opened
// (gone, or another sample rate than the output): no mic, the player is told.
switchMic = { |name|
	var wanted = if(name.isEmpty) { nil } { name };
	"audience mic: %".format(wanted ? "none").postln;
	stopTrack.value;
	s.sync;
	s.quit;
	50.do { if(s.serverRunning) { 0.1.wait } };
	0.3.wait;
	useInput.(if(wanted.isNil or: { inputs.value.includesEqual(wanted) }) { wanted });
	micNotches = [];
	if(micDevice != wanted or: { bootOn.(s.options.outDevice).not }) {
		useInput.(nil);
		if(s.serverRunning.not and: { bootOn.(s.options.outDevice).not } and: { bootOn.(nil).not }) {
			toPlayer.sendMsg('/ce/micError', name, "no output could be opened: SuperCollider stopped");
			1.exit;
		};
		addRecorder.value;
		s.sync;
		toPlayer.sendMsg('/ce/micError', name, "cannot open this input (gone, or another sample rate than the output)");
	} {
		addRecorder.value;
		s.sync;
		micMeterStart.value;
		toPlayer.sendMsg('/ce/mic', name);
	};
};
OSCdef(\ce_host_inputs, {
	toPlayer.sendMsg('/ce/inputs', micDevice ? "", *inputs.value);
}, '/ce/inputs').permanent_(true);
OSCdef(\ce_host_mic, { |msg|
	{
		{ switchMic.(msg[1].asString) }.try { |e| e.reportError; toPlayer.sendMsg('/ce/micError', msg[1].asString, e.errorString) }
	}.fork(SystemClock)
}, '/ce/mic').permanent_(true);
OSCdef(\ce_host_micgain, { |msg|
	micGain = msg[1].asFloat.clip(-60, 0);
	sendMicMix.value;
}, '/ce/micgain').permanent_(true);
OSCdef(\ce_host_micmix, { |msg|
	micMute = msg[1].asInteger == 1;
	micSolo = msg[2].asInteger == 1;
	micMonitor = msg[3].asInteger == 1;
	sendMicMix.value;
}, '/ce/micmix').permanent_(true);
quitEngine = { fork { ~ce !? { |c| c.dawLeave }; stopTrack.value; s.sync; s.quit; 0.exit } };
OSCdef(\ce_host_quit, { quitEngine.value }, '/ce/quit').permanent_(true);

// A player that dies without /ce/quit (killed, crashed) would leave sclang and its server behind, holding the Launch
// Control's MIDI and the ports: the next player's engine can hang connecting to that MIDI. Every 3 s SC checks that
// the player's process (CE_PLAYER_PID, set by sc-link.mjs) still exists; once it is gone, SC ends as on /ce/quit.
~cePlayerWatch.stop;
~cePlayerWatch = playerPid !? { |pid| Routine {
	loop {
		3.wait;
		"kill -0 %".format(pid).unixCmd({ |code|
			if(code != 0 and: { playerGone.not }) {
				playerGone = true;
				"the player (pid %) is gone: SC ends".format(pid).postln;
				quitEngine.value } }, false) }
}.play(SystemClock) };

// After the laptop slept, the language catches up on everything it missed and floods the server ("scheduler queue
// is full"): no more sound, keys and pads stay dark. A watchdog notices the jump in time (> 4 s between its 1 s
// ticks), clears the server's queue and starts the current track again, cleanly at bar 0.
~ceWake.stop;
~ceWake = Routine { var last = Main.elapsedTime, now;
	loop {
		1.wait;
		now = Main.elapsedTime;
		if((now - last) > 4 and: { current.notNil } and: { s.serverRunning }) {
			"woke up after % s: clearing the server queue, starting % again".format((now - last).round(0.1), current.basename).postln;
			s.sendMsg('/clearSched');
			fork { { loadTrack.(current, currentSlots) }.try { |e| e.reportError; toPlayer.sendMsg('/ce/error', e.errorString) } };
		};
		last = now;
	}
}.play(SystemClock);

s.waitForBoot {
	s.sync;
	micMeterStart.value;
	if(mute) { "SC engine muted (CE_SC_MUTE=1): the master plays into a private bus".postln };
	toPlayer.sendMsg('/ce/ready');
	"SC engine ready: waiting for the player (UDP %)".format(NetAddr.langPort).postln;
	if(s.actualSampleRate < 44000) {
		"The audio output runs at % Hz (Bluetooth headset in call mode?): choose another output.".format(s.actualSampleRate.round).warn };
};
)
