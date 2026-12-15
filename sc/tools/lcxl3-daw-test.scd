// LC XL 3 DAW-mode device test (docs/reference/lcxl3-daw-mode.md, epic lcxl3-daw-mode task 001): switches the
// connected Launch Control XL 3s (and a Launchkey MK4, for its survey) into DAW mode, steps through the phases below
// and tells the player on the LC's screen what to do. Every MIDI message from every input is printed with its port,
// one line each, and every message the script sends is a line starting with >>>; read the log afterwards.
// Run (the player may keep running; it does not hear the LC on the DAW pages):
//   /Applications/SuperCollider.app/Contents/MacOS/sclang sc/tools/lcxl3-daw-test.scd | tee lcxl3-daw-test.log
// On the LC, in every phase: Play = next phase, Record = "yes" to the question on the screen.
// Environment: CE_DAW_TEST_PHASE  seconds before a phase ends without Play (default 90)
//              CE_DAW_TEST_ONLY   comma list of phase ids to run (default all), e.g. query,knob,mode-btn
//              CE_DAW_TEST_LC     only LCs whose port name contains this text (e.g. LCXL3 1); default every LC
//              CE_DAW_TEST_DRY=1  send nothing to the devices (checks that the script runs)
// Phases (id: what it answers):
//   query       mode query (ch 8 CC 30) in Custom Mode 1 and on a DAW page; feature replies (pickup, curve, channel)
//   page1/2     DAW Mixer / Control page: do Page and Track report, does the LC change page by itself?
//   knob        knob feedback: host sets knobs 1-3 (ch 16), turning continues from there?
//   fader-def   DAW Fader Pickup at its default, host fader position 64: when does fader 1 report?
//   fader-on    the same with pickup on (ch 7 CC 70 = 127)
//   fader-off   the same with pickup off (ch 7 CC 70 = 0)
//   colours     custom-mode colours (from the .syx files) on the DAW page, flipping with Custom Mode 1 and 2
//   flash       LED flash (ch 2) and pulse (ch 3) on buttons 1-2 and knobs 1-2
//   mode-tap    Mode alone, tapped and held: does the LC change or report?
//   mode-btn    Mode + button 1 with auto-return, no repaint: time until knobs answer, screen and LEDs kept?
//   mode-hold   fader moves while Mode is held, Mode released without a button: lost or sent later?
//   mode-hold-btn  the same, then a button while Mode is held
//   mode-taps   Mode + button 1, then fast taps: presses lost; auto-return with repaint
//   shift-mode  Shift + Mode in DAW mode: does the menu open; encoder curve (CC 121), global channel (CC 100)
//   settings    host sets encoder curve (ch 7 CC 121 = 2) and global channel (CC 100 = 1), queries, sets 1 / 0 back
// Phase 2 of set mode (epic lc-extended-controls, task 001; CE_DAW_TEST_ONLY=touch,pulse,mode-leds,menu-text):
//   touch       knob touch: with the feature controls on (9F 0B 7F), does touching a knob report (ch 7 CC 71 or other)?
//   pulse       pulse speed and colours of the surface: edited column (top button pulses in its hue), armed column
//               (button 1 green, button 2 red pulse), a press waiting for the bar (flash)
//   mode-leds   Mute/Select and Solo/Arm in both of their button-mode colours, the small button (CC 104) lit
//   menu-text   the stem menu's three screen lines (path, item, meta) at full length
//   lk-on       Launchkey DAW mode: what reports on DAW Out; pad and button LEDs echo each press
//   lk-knobs    Launchkey knobs and mod wheel with the encoders in Plugin mode (ch 7 CC 30 = 2)
//   lk-drum     Launchkey drum pads on the DAW port (ch 7 CC 84 = 1, pad layout Drum: CC 29 = 1)
//   lk-flash    Launchkey pad LEDs flash (ch +1) and pulse (ch +2)
//   lk-screen   Launchkey screen: stationary display, three lines
// At the end (and on Ctrl-C) DAW mode goes off (9F 0C 00) on every device: the LC is back in Custom Mode 1.
(
var start = Main.elapsedTime, names = (), t, log, show, sx;
var len = ("CE_DAW_TEST_PHASE".getenv ? "90").asFloat, dry = "CE_DAW_TEST_DRY".getenv == "1";
var only = "CE_DAW_TEST_ONLY".getenv !? { |s| s.split($,) }, lcPick = "CE_DAW_TEST_LC".getenv;
var lcs = [], lk, bySrc = (), lkSrcs = Set[], lcDo, lkSeen = Set[], lkEcho = false;
var page = 1, autoReturn = false, repaint = false, onReturn, next = false, current = "", lines = [], paint;
var dawOn = false, daw, query, setPage, rainbow, custom, screen, lkScreen, phases, find;
t = { (Main.elapsedTime - start).round(0.001) };
log = { |txt| "% | >>> %".format(t.(), txt).postln };
sx = { |o, id, bytes| o.sysex(Int8Array[0xF0, 0, 0x20, 0x29, 2, id] ++ Int8Array.newFrom(bytes) ++ Int8Array[0xF7]) };
MIDIClient.init(verbose: false);
MIDIClient.sources.do { |src| names[src.uid] = "% / %".format(src.device, src.name) };
"Inputs:".postln; MIDIClient.sources.do { |src| "  %".format(names[src.uid]).postln };
MIDIIn.connectAll;
find = { |test|
	if(dry) { [] } {
		MIDIClient.destinations.select { |d| test.(d.device ++ " " ++ d.name) and: { (d.device ++ d.name).contains("DAW") } }
			.collect { |d|
				var o = MIDIOut.newByName(d.device, d.name);
				var src = MIDIClient.sources.detect { |s| s.device == d.device and: { s.name.contains("DAW") } };
				o.latency = 0; "DAW port: % / %".format(d.device, d.name).postln;
				(out: o, dev: d.device, src: src !? { src.uid }) } } };
lcs = find.({ |s| s.contains("LCXL3") and: { lcPick.isNil or: { s.contains(lcPick) } } });
lk = find.({ |s| s.contains("Launchkey") }).first;
lcs.do { |d| bySrc[d.src] = d };
lk !? { lkSrcs.add(lk.src) };
if(lcs.isEmpty and: { dry.not }) { "No LC XL 3 DAW port found: plug one in and run again".warn };
lcDo = { |fn| lcs.do { |d| fn.(d.out, d) } };
daw = { |on|
	if(on or: { dawOn }) {
		dawOn = on;
		lcDo.({ |o| o.noteOn(15, 12, if(on, 127, 0)) });
		if(on.not) { lk !? { lk.out.control(6, 84, 0); lk.out.noteOn(15, 12, 0) } };
		log.("daw mode %".format(if(on, "on (lc)", "off (lc, lk)"))) } };
ShutDown.add { daw.(false) };
query = { |...nums| lcDo.({ |o| nums.do { |n| o.control(7, n, 0) } }); log.("query ch 8 CC %".format(nums)) };
setPage = { |p| page = p; lcDo.({ |o| o.control(6, 30, p) }); log.("ch 7 CC 30 = %".format(p)) };
// test colours: bottom rows two rainbows, knob rows red / yellow / green, side buttons in their own colours
rainbow = { |o|
	[37, 38, 39, 40, 41, 42, 43, 44].do { |i, k| o.control(0, i, [5, 9, 13, 21, 37, 45, 49, 53][k]) };
	[45, 46, 47, 48, 49, 50, 51, 52].do { |i, k| o.control(0, i, [53, 49, 45, 37, 21, 13, 9, 5][k]) };
	(13..36).do { |i, k| o.control(0, i, [5, 13, 21][k div: 8]) };
	o.control(0, 65, 13); o.control(0, 66, 49); o.control(0, 104, 53);
	o.control(0, 106, 45); o.control(0, 107, 45); o.control(0, 103, 13); o.control(0, 102, 13);
	o.control(0, 118, 5); o.control(0, 116, 21) };
// the colour bytes stored in midi-layouts/lcxl3-mode1.syx and -mode2.syx (the same in both): knob rows 5 / 9 / 13,
// top buttons 25, bottom buttons 37
custom = { |o|
	(13..36).do { |i, k| o.control(0, i, [5, 9, 13][k div: 8]) };
	(37..44).do { |i| o.control(0, i, 25) };
	(45..52).do { |i| o.control(0, i, 37) } };
paint = rainbow;
// stationary display (target 0x35), arrangement 2: three text lines
screen = { |o, lines|
	sx.(o, 0x15, [4, 0x35, 0x62]);
	lines.do { |txt, f| sx.(o, 0x15, [6, 0x35, f] ++ txt.ascii) };
	sx.(o, 0x15, [4, 0x35, 0x7F]) };
lkScreen = { |lines|
	lk !? {
		sx.(lk.out, 0x14, [4, 0x20, 0x62]);
		lines.do { |txt, f| sx.(lk.out, 0x14, [6, 0x20, f] ++ txt.ascii) };
		sx.(lk.out, 0x14, [4, 0x20, 0x7F]) } };
show = { |type, src, chan, num, val|
	"% | % | % ch % % %".format(t.(), names[src] ? src, type, chan + 1, num ? "", val ? "").postln };
MIDIFunc.cc({ |val, num, chan, src|
	var d = bySrc[src];
	show.("cc", src, chan, num, val);
	if(d.notNil and: { chan == 0 } and: { val > 0 }) {
		if(num == 116) { next = true; log.("next (play)") };
		if(num == 118) { log.("answer: yes (%)".format(current)) } };
	if(d.notNil and: { autoReturn } and: { chan == 6 } and: { num == 30 } and: { val != page }) {
		d.out.control(6, 30, page);
		log.("auto-return: % ch 7 CC 30 = %%".format(d.dev, page, if(repaint, ", repaint", "")));
		if(repaint) { paint.(d.out); screen.(d.out, lines) };
		onReturn !? { fork { onReturn.(d) } } };
	if(lkEcho and: { lkSrcs.includes(src) } and: { chan == 0 } and: { val > 0 }) { lk.out.control(0, num, 45) } });
MIDIFunc.noteOn({ |val, num, chan, src|
	show.("noteOn", src, chan, num, val);
	if(lkEcho and: { lkSrcs.includes(src) } and: { val > 0 }) { lkSeen.add([chan, num]); lk.out.noteOn(chan, num, 45) } });
MIDIFunc.noteOff({ |val, num, chan, src| show.("noteOff", src, chan, num, val) });
MIDIFunc.bend({ |val, chan, src| show.("bend", src, chan, val) });
MIDIFunc.sysex({ |data, src|
	"% | % | sysex %".format(t.(), names[src] ? src, data.collect { |b| b.asHexString(2) }.join(" ")).postln });
phases = [
	(id: 'query', fixed: 5, lines: ["query", "hands off", "a few seconds"], setup: {
		setPage.(6); 0.5.wait; query.(30, 70, 121, 100);
		1.wait; setPage.(1); 0.5.wait; query.(30, 70, 121, 100);
		1.wait; lcDo.({ |o| o.noteOn(15, 11, 127) }); log.("feature controls: all (9F 0B 7F)");
		0.3.wait; query.(30, 70, 121, 100, 113);
		1.wait; lcDo.({ |o| o.noteOn(15, 11, 0) }); log.("feature controls: daw set (9F 0B 00)") }),
	(id: 'page1', lines: ["page 1: page up 2x", "track right 2x", "lc changed? rec"],
		setup: { setPage.(1); 0.3.wait; paint = rainbow; lcDo.(rainbow) }),
	(id: 'page2', lines: ["page 2: page up 2x", "track right 2x", "lc changed? rec"],
		setup: { setPage.(2); 0.3.wait; lcDo.(rainbow) }),
	(id: 'knob', lines: ["knob 1 down", "knob 2 up, knob 3", "app set 127/0/64"], setup: {
		setPage.(1); 0.3.wait;
		lcDo.({ |o| o.control(15, 13, 127); o.control(15, 14, 0); o.control(15, 15, 64) });
		log.("ch 16 CC 13 = 127, CC 14 = 0, CC 15 = 64") }),
	(id: 'fader-def', lines: ["pickup default", "fader 1 to bottom", "then slowly up"], setup: {
		query.(70); lcDo.({ |o| o.control(15, 5, 64) }); log.("ch 16 CC 5 = 64") }),
	(id: 'fader-on', lines: ["pickup on", "fader 1 to bottom", "then slowly up"], setup: {
		lcDo.({ |o| o.control(6, 70, 127) }); log.("ch 7 CC 70 = 127"); 0.2.wait; query.(70);
		lcDo.({ |o| o.control(15, 5, 64) }); log.("ch 16 CC 5 = 64") }),
	(id: 'fader-off', lines: ["pickup off", "fader 1 to bottom", "then slowly up"], setup: {
		lcDo.({ |o| o.control(6, 70, 0) }); log.("ch 7 CC 70 = 0"); 0.2.wait; query.(70);
		lcDo.({ |o| o.control(15, 5, 64) }); log.("ch 16 CC 5 = 64") }),
	(id: 'colours', lines: ["colours flip", "same as custom", "mode? rec = yes"], setup: {
		paint = custom; lcDo.(custom);
		fork { while { current == 'colours' } {
			[6, 1, 7, 1].do { |p| if(current == 'colours') {
				setPage.(p); 0.2.wait;
				if(p == 1) { lcDo.({ |o| custom.(o); screen.(o, ["colours: daw", "same as custom", "mode? rec = yes"]) }) };
				4.wait } } } } },
		end: { setPage.(1); 0.3.wait; lcDo.(custom) }),
	(id: 'flash', lines: ["btn 1 blinks? tap", "btn 2 pulses? tap", "knob 1 blinks? rec"], setup: {
		setPage.(1); 0.3.wait; lcDo.({ |o| custom.(o); o.control(0, 37, 5); o.control(1, 37, 45); o.control(2, 38, 45);
			o.control(0, 13, 5); o.control(1, 13, 45); o.control(2, 14, 45) });
		log.("static 5 + ch 2 CC 37 = 45, ch 3 CC 38 = 45, static 5 + ch 2 CC 13 = 45, ch 3 CC 14 = 45") },
		end: { lcDo.(custom) }),
	(id: 'mode-tap', lines: ["tap mode 3x", "hold mode 3 s", "lc changed? rec"], setup: { setPage.(1) }),
	(id: 'mode-btn', auto: true, lines: ["mode + btn 1; is", "this text still", "here? rec = yes"],
		setup: { setPage.(1); 0.3.wait; lcDo.(custom) },
		onReturn: { |d| 15.wait; if(current == 'mode-btn') { screen.(d.out, ["leds still lit?", "rec = yes", "play = next"]);
			log.("screen rewritten, leds not repainted") } }),
	(id: 'mode-hold', auto: true, rep: true, lines: ["hold mode, then", "move fader 1, let", "go of mode; play"],
		setup: { setPage.(1); 0.3.wait; lcDo.(custom) }),
	(id: 'mode-hold-btn', auto: true, rep: true, lines: ["hold mode, fader 1", "then btn 2, let go", "play = next"],
		setup: { setPage.(1); 0.3.wait; lcDo.(custom) }),
	(id: 'mode-taps', auto: true, rep: true, lines: ["mode+btn 1, then", "tap btn 9 fast 5x", "lit again? rec"],
		setup: { setPage.(1); 0.3.wait; lcDo.(custom) }),
	(id: 'shift-mode', lines: ["hold shift, tap", "mode: menu? rec", "leave: tap mode"],
		setup: { setPage.(1); query.(30, 121, 100) }, end: { query.(30, 121, 100); 0.5.wait; setPage.(1) }),
	(id: 'settings', fixed: 6, lines: ["settings", "hands off", "a few seconds"], setup: {
		var set = { |num, v| lcDo.({ |o| o.control(6, num, v) }); log.("ch 7 CC % = %".format(num, v)); 0.5.wait;
			query.(num); 0.5.wait };
		setPage.(1); query.(121, 100); 0.5.wait;
		set.(121, 2); set.(121, 1); set.(100, 1); set.(100, 0) }),
	(id: 'touch', lines: ["touch knob 1, no", "turn; then knob 9", "reported? rec"], setup: {
		setPage.(1); 0.3.wait; lcDo.({ |o| o.noteOn(15, 11, 127) }); log.("feature controls: all (9F 0B 7F)") },
		end: { lcDo.({ |o| o.noteOn(15, 11, 0) }); log.("feature controls: daw set (9F 0B 00)") }),
	(id: 'pulse', lines: ["col 1 pulses blue", "col 2: green + red", "col 3 flash; rec"], setup: {
		setPage.(1); 0.3.wait; lcDo.({ |o| custom.(o);
			o.control(0, 37, 45); o.control(2, 37, 45);
			o.control(2, 38, 21); o.control(2, 46, 5);
			o.control(0, 39, 25); o.control(1, 39, 13) });
		log.("ch 3 CC 37 = 45; ch 3 CC 38 = 21, CC 46 = 5; static 25 + ch 2 CC 39 = 13") },
		end: { lcDo.(custom) }),
	(id: 'mode-leds', lines: ["mute/select and", "solo/arm: 2 colours", "small btn lit? rec"], setup: {
		setPage.(1); 0.3.wait;
		lcDo.({ |o| o.control(0, 104, 53) });
		fork { while { current == 'mode-leds' } {
			[[3, 45], [5, 13]].do { |c| if(current == 'mode-leds') {
				lcDo.({ |o| o.control(0, 66, c[0]); o.control(0, 65, c[1]) });
				log.("CC 66 = %, CC 65 = %".format(c[0], c[1])); 2.wait } } } } },
		end: { lcDo.({ |o| [65, 66, 104].do { |n| o.control(0, n, 0) } }) }),
	(id: 'menu-text', lines: ["bass > bassFM", "bass fm octave 2", "e3 F v2 18 chars"], setup: { setPage.(1) }),
	(id: 'lk-on', lk: true, lines: ["lk: tap pads,", "buttons, keys", "play = next"], setup: {
		lk.out.noteOn(15, 12, 127); log.("lk daw mode on"); 0.5.wait;
		lk.out.control(7, 29, 0); lk.out.control(7, 30, 0); log.("lk query ch 8 CC 29, 30"); lkEcho = true }),
	(id: 'lk-knobs', lk: true, lines: ["lk: turn knob 1,", "knob 8, mod wheel", "play = next"], setup: {
		lk.out.control(6, 30, 2); log.("lk ch 7 CC 30 = 2 (encoders: plugin)") }),
	(id: 'lk-drum', lk: true, lines: ["lk: drum pads now", "tap pads; lit?", "rec = yes"], setup: {
		lk.out.control(6, 84, 1); lk.out.control(6, 29, 1); log.("lk ch 7 CC 84 = 1, CC 29 = 1 (drum layout on daw)") }),
	(id: 'lk-flash', lk: true, lines: ["lk pads blink", "or pulse? rec", "play = next"], setup: {
		lkEcho = false;
		lkSeen.do { |cn, k| lk.out.noteOn(cn[0] + 1 + (k % 2), cn[1], 21) };
		log.("lk flash (ch +1) / pulse (ch +2) on % pads".format(lkSeen.size)) }),
	(id: 'lk-screen', lk: true, lines: ["lk screen shows", "cerulean echoes?", "rec = yes"], setup: {
		lkScreen.(["cerulean", "echoes", "lk screen"]); log.("lk screen, target 0x20") },
		end: { lk.out.control(6, 84, 0); lk.out.noteOn(15, 12, 0); log.("lk daw mode off") })
];
"% | listening (phase timeout % s%)".format(t.(), len, if(dry, ", dry", "")).postln;
fork {
	2.wait; daw.(true); 0.5.wait;
	phases.do { |p|
		var t0;
		if((only.isNil or: { only.any { |s| s.asSymbol == p[\id] } }) and: { p[\lk] != true or: { lk.notNil } }) {
			current = p[\id]; lines = p[\lines]; autoReturn = p[\auto] ? false; repaint = p[\rep] ? false;
			onReturn = p[\onReturn]; next = false;
			log.("phase %: %".format(p[\id], p[\lines].join(" / ")));
			if(dry.not) { p[\setup].value };
			lcDo.({ |o| screen.(o, p[\lines]) });
			t0 = Main.elapsedTime;
			while { (Main.elapsedTime - t0) < (p[\fixed] ? len) and: { p[\fixed].notNil or: { next.not } } } { 0.05.wait };
			current = ""; autoReturn = false;
			if(dry.not) { p[\end].value } } };
	daw.(false);
	1.wait; 0.exit;
};
)
