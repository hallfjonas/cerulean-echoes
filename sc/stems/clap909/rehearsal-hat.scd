// Closed hat from 030's tops, with the rehearsal sequencer supplying the rhythm.
(
gate: false,
strip: (roomR: 0.12),
update: { |col| col[\ce].performSeqButton(col) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), file = col[\kit][\hat];
	ce.performSeqHits(col, k, \hat).collect { |hit|
		kit[\smp].(file, "RolandTR909_hh:0", 0.75 * hit[\vel], (lpOn: 1, bright: col.knob(\k3),
			lo: 6000, hi: 20000, tone: kit[\fog], hp: 2500, pan: 0.56, at: hit[\at], rate: 1.12), \clap909)
	}
}
)
