// Column code of the bass-synth kick (from the opus kick, 016): a sine kick on C2 with a pitch drop, a sub thump on C1, a
// light 909 click. Its knobs are three of the ten shared bass-synth jobs (~ce.bassSynth): every job acts on the kick, the
// rumble and the sub. Wumms (column 8's fader): louder, longer, deeper thump, driven. Button 1: what plays between the
// four straight kicks (bass-kick.scd with patterns): nothing; Ghost, a quiet kick on the 3rd 16th of each beat; Bounce,
// a softer kick on the 2nd; Rumble, darker, longer kicks on the 2nd and 3rd. Button 2 held: double time, a full kick on
// every 8th. Out in the Break. Brightness (a job only the kick reads, neutral at half): darker thump and no
// click ↔ more click and an open top.
(
var between = [[0, 0, 0, 0], [0, 0, 0.3, 0], [0, 0.5, 0, 0], [0, 0.5, 0.4, 0]];   // by pattern: the level of each 16th of a beat
(
states: (room: 0),
strip: (roomR: \room),
start: { |col, ce| ce.bassStart(col) },
update: { |col, send| col.setState(\room, 0.9 * 0.5 * col[\ce].bassSynth(col[\track])[\space], send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], b = (k / 16).floor, step = if(col.held(\b2)) { 2 } { 4 };
	var pat = col[\patLatch].atBar(b), soft = between[pat][k % 4], rumble = pat == 3;
	var j, p, w, gw, lp, tn, dec, sweep, br, adsr = kit[\adsr];
	var anchor = k % step == 0;
	var activity = if(tr[\performanceLayout] == true) { ce.patchValue(("slot." ++ col[\slot]).asSymbol, \activity) } ? 0.5;
	// In the performance instrument, Activity adds quiet pickups before beats 3 and 1.
	var pickup = (k % 16 == 7 and: { activity >= 0.65 }) or: { k % 16 == 15 and: { activity >= 0.85 } };
	var punch2 = { |p, soft, round| soft + ((round - soft) * p) };
	if(tr.breakAt(b) or: { anchor.not and: { pickup.not } and: { soft <= 0 } }) { [] } {
		j = ce.bassSynth(tr); p = j[\punch]; tn = ce.bassTune(tr);
		dec = 2 ** ((j[\decay] - 0.5) * 2); sweep = 2 * j[\sweep]; br = 2 ** ((j[\brightness] - 0.5) * 2);
		w = ce.wumms(tr); gw = 0.85 * kit[\dB].(1.5 * w) * kit[\dB].(3 * j[\pump]);
		if(anchor.not) { if(soft > 0) { gw = gw * soft; dec = dec * if(rumble) { 1.3 } { 0.65 }; if(rumble) { br = br * 0.5 } } {
			gw = gw * 0.4; dec = dec * 0.65 } };
		lp = (lpOn: 1, bright: 0, lo: 600, hi: 600, tone: kit[\tone], hold: if(anchor) { step } { 1 },
			cutMul: (2 ** ((j[\filter] - 0.5) * 6)) * (1 - (0.6 * j[\motion] * ce.sine(b / 2))) * br.sqrt,
			shape: ((0.25 * w) + (0.7 * j[\drive])).min(0.95));
		[
			kit[\syn].(\sine, 36 + tn, gw, lp ++ (penv: (punch2.(p, 10, 20) + (6 * w)) * sweep, pd: punch2.(p, 0.1, 0.06))
				++ adsr.(punch2.(p, 0.014, 0.005), punch2.(p, 0.6, 0.45) * (1 + (0.4 * w)) * dec, 0, 0.06)),
			kit[\smp].("tr909/bd-01.wav", "RolandTR909_bd:0", punch2.(p, 0, 0.15) * gw * (br - 0.5).max(0) * 2,
				lp ++ (hold: -1, rate: tn.midiratio), \sdSampleMod),
			kit[\syn].(\sine, 24 + tn, (0.3 + (0.25 * w)) * gw, lp ++ adsr.(0.01, 0.35 * dec, 0, 0.1))
		].reject { |n| n.amp <= 0 }
	}
}
)
)
