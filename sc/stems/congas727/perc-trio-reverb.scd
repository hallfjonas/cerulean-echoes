// Congas, bongos and agogo share a Reverb knob. The old sends are at the 40% default.
(
var code = (thisProcess.nowExecutingPath.dirname +/+ "perc-trio.scd").load;
var amount = { |v, start| if(v <= 0.4) { v.linlin(0, 0.4, 0, start) } { v.linlin(0.4, 1, start, 0.95) } };
code.putAll((
	states: (percRoom: 0.2, bongoRoom: 0.65),
	strip: (lanes: [(name: \main, orbit: 1, roomR: \percRoom), (name: \space, orbit: 2, roomR: \bongoRoom, echoSend: 0.55)]),
	update: { |col, send|
		var v = col.knob(\k2);
		col.setState(\percRoom, amount.(v, 0.2), send);
		col.setState(\bongoRoom, amount.(v, 0.65), send)
	}
))
)
