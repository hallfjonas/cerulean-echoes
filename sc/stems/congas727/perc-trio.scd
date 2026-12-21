// Column code of the perc trio (019-lsd-opus): congas, space bongos and agogo in one column, a level knob each (0 = out),
// like the tops. Knob 1: the TR-727 conga as low, mid and high drum and a slap (one sample at three pitches), with a
// few ghost notes. Knob 2: the 727 bongos on a lane of their own, deep in orbit 2's hall and long echo, their pitch
// moving from bar to bar; every fourth bar a Visco space drum hit. Knob 3: the 727 agogo, high and low, and the 808
// cowbell. Brightness and room of the congas and agogo are fixed. Three patterns: Rolling, Latin (a tumbao and a 3-2
// clave on the cowbell), Pillow. Button 2 held: a conga run on every 16th.
(
strip: (lanes: [(name: \main, orbit: 1, roomR: 0.2), (name: \space, orbit: 2, roomR: 0.65, echoSend: 0.55)]),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, s = k % 16, out = List[];
	var v = col[\patLatch].atBar(b), lvConga = col.knob(\k1), lvBell = col.knob(\k3);
	var lvBongo = if(col[\stem][\controls][\k2][\param] == "space") { 0.4 } { col.knob(\k2) };
	var hit = { |rel, tag, g, args, lane = \main| out.add(kit[\smp].(rel, tag, g, args, \congas727).put(\lane, lane)) };
	var tone = (lpOn: 1, bright: 0.5, lo: 1000, hi: 12000, tone: kit[\fog]);
	var conga = { |c, g| if(lvConga > 0) { var x = (l: [0.85, 0], m: [1, 0], h: [1.3, 0], s: [1.15, 1])[c];
		hit.("tr727/perc-04.wav", "RolandTR727_perc:4", g * lvConga * if(x[1] > 0) { 1.15 } { 1 },
			tone ++ (rate: x[0], hp: if(x[1] > 0) { 500 } { 0 }, pan: 0.42 + (0.16 * ce.sine(k / 64)))) } };
	var bongo = { |hi, g, pan| if(lvBongo > 0) { hit.(["tr727/perc-03.wav", "tr727/perc-02.wav"][hi.binaryValue],
		"RolandTR727_perc", g * lvBongo, (lpOn: 1, bright: 0.6, lo: 1500, hi: 14000, tone: kit[\fog], pan: pan,
			rate: [1, 1.12, 0.89, 1.26][b % 4]), \space) } };
	var bell = { |which, g| if(lvBell > 0) { hit.(["tr727/perc-00.wav", "tr727/perc-01.wav", "tr808/cb-00.wav"][which],
		"agogo", g * lvBell, tone ++ (bright: 0.6, hp: 400, pan: [0.62, 0.58, 0.38][which])) } };
	var figs = [
		[".. hm.. l.. m.h.. l.", [[3, true, 0.3], [11, false, 0.26]], "0.1.0..10.1.0..."],
		["..s. ..hh..s. .hl.", [[6, true, 0.26], [7, false, 0.2], [14, true, 0.3]], "2..2..2...2.2..."],
		["l.. m.. h.l.. m.h..", [[2, false, 0.28], [10, true, 0.26], [15, true, 0.2]], "0..1..0.1..0..1."]
	][v];
	var cs = figs[0].reject(_ == $ ), c = cs[s];
	if(c != $.) { conga.(c.asSymbol, [0.24, 0.18, 0.22, 0.2][s % 4]) } {
		if(ce.rand(k * 0.71) < 0.18) { conga.(\m, 0.07) } };
	figs[1].do { |x| if(x[0] == s) { bongo.(x[1], x[2], if(x[1]) { 0.25 } { 0.75 }) } };
	if((b % 4) == 3 and: { s == 12 } and: { lvBongo > 0 }) { hit.("viscospacedrum/misc-00.wav", "ViscoSpaceDrum_misc",
		0.25 * lvBongo, (lpOn: 1, bright: 0.5, lo: 2000, hi: 12000, tone: kit[\fog], pan: 0.5), \space) };
	if(figs[2][s] != $.) { var d = figs[2][s].digit; bell.(d, if(d == 2) { 0.22 } { [0.2, 0.14][s % 2] }) };
	if(col.held(\b2)) { conga.([\h, \m, \l, \m][s % 4], 0.12 + (0.008 * s)) };
	out
}
)
