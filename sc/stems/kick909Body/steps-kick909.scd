// The 909 kick's hits from the step sequencer (performseq.scd, profile kick): button 1 picks one of its four patterns, held it
// plays the pattern at double speed. A kick may ring until the next one, or the bar's end.
{ |col, k|
	var ce = col[\ce], double = ce.performSeqDoubleOn(col);
	ce.performSeqHits(col, k, \kick, double).collect { |hit|
		(at: hit[\at], dur: if(double) { 2 - hit[\at] } { if(hit[\hold] < 1) { hit[\hold] } { ce.performSeqGap(col, k, 16) - hit[\at] } },
			t: k / 16, note: 0, vel: hit[\vel]) }
}
