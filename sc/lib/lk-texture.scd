// Launchkey texture strips and a shared pan control layout. The frame supplies reverb defaults by pad column.
{ |room|
var top = [40, 41, 42, 43, 48, 49, 50, 51], bottom = [36, 37, 38, 39, 44, 45, 46, 47];
var column = { |n| top.indexOf(n) ?? { bottom.indexOf(n) } };
var editor = [
	(knob: 8, label: "Pan", min: -100, max: 100, unit: \pan, home: 0.5, control: \panCentre),
	(knob: 10, label: "Speed", min: 0.04, max: 8, unit: "Hz", scale: "exp", control: \panRate),
	(knob: 5, label: "Strength", min: 0, max: 100, unit: '%', control: \panDepth)
];
var defaults = { |n| [0, 0.5, 0, 0, 0, 0, room[column.(n)], 0.5, nil, 0.4] };
var audioValue = { |spec, v|
	if(spec[\scale] == "exp") { v.linexp(0, 1, spec[\min], spec[\max]) } { v }
};
var roomSend = { |v| 0.1 + (0.85 * v) };
(
	top: top, bottom: bottom, editor: editor,
	knobNames: ["Level", "Frequency", "Offset", "Burst", "Pan strength", "Delay", "Reverb", "Pan"],
	defaults: defaults,
	lanes: (36..51).collect { |n| var v = defaults.(n), fx = ();
		editor.do { |spec| fx[spec[\control]] = audioValue.(spec, v[spec[\knob] - 1]) };
		(name: n.asString.asSymbol, orbit: 1, level: 1.0, roomR: roomSend.(v[6]), echoSend: 0, textureFx: fx)
	},
	turn: { |ce, note, knob, v, send|
		var strip = ce.stripNode[\lk][note.asString.asSymbol], spec = editor.detect { |e| e[\knob] == knob };
		case
		{ spec.notNil } { send.([\n_set, strip, spec[\control], audioValue.(spec, v)]) }
		{ knob == 6 } { send.([\n_set, strip, \dDirect, 0.85 * v]) }
		{ knob == 7 } { send.([\n_set, strip, \rDirect, roomSend.(v)]) };
	}
)
}
