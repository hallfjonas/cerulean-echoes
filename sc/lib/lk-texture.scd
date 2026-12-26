// Launchkey texture strips and a shared pan control layout. The frame supplies reverb defaults by pad column.
{ |room|
var top = [40, 41, 42, 43, 48, 49, 50, 51], bottom = [36, 37, 38, 39, 44, 45, 46, 47];
var column = { |n| top.indexOf(n) ?? { bottom.indexOf(n) } };
var ids = [\glitch, \hiss, \braaam, \accents, \ticks, \metal, \riser, \clank,
	\morse, \drone, \shimmer, \rumble, 'reverse-crash', \wind, \static, \birds];
var names = ["Glitch", "Hiss", "Braaam", "Accents", "Ticks", "Metal", "Riser", "Clank",
	"Morse", "Drone", "Shimmer", "Rumble", "Crash rev", "Wind", "Static", "Birds"];
var defaults = { |n| [0, 0.5, 0, 0, 0, 0, room[column.(n)], 0.5, nil, 0.4] };
var roomSend = { |v| 0.1 + (0.85 * v) };
(
	top: top, bottom: bottom, ids: ids, names: names,
	editor: [(knob: 8), (knob: 10), (knob: 5)],
	knobNames: ["Level", "Frequency", "Offset", "Burst", "Pan strength", "Delay", "Reverb", "Pan"],
	defaults: defaults,
	lanes: (36..51).collect { |n| var v = defaults.(n);
		(name: n.asString.asSymbol, orbit: 1, level: 1.0, roomR: roomSend.(v[6]), echoSend: 0,
			patch: (id: ids[n - 36], label: names[n - 36], pad: n, knobs: (pan: 8, speed: 10, strength: 5)))
	},
	turn: { |ce, note, knob, v, send|
		var strip = ce.stripNode[\lk][note.asString.asSymbol];
		switch(knob,
			6, { send.([\n_set, strip, \dDirect, 0.85 * v]) },
			7, { send.([\n_set, strip, \rDirect, roomSend.(v)]) });
	}
)
}
