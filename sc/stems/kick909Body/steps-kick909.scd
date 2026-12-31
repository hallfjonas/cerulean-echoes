// The 909 kick's hits from the step sequencer (performseq.scd, profile kick). Button 1's pattern leaves its gap in them: the
// last beat of every 4th bar, or the second half of every 8th. A kick may ring until the next one, or the bar's end.
{ |col, k|
	var ce = col[\ce], b = (k / 16).floor, s = k % 16, hits = ce.performSeqHits(col, k, \kick);
	var gap = switch(col[\patLatch].atBar(b).asInteger, 1, { b % 4 == 3 and: { s >= 12 } }, 2, { b % 8 == 7 and: { s >= 8 } }, { false });
	if(gap) { [] } { hits.collect { |hit|
		(at: hit[\at], dur: if(hit[\hold] < 1) { hit[\hold] } { ce.performSeqGap(col, k, 16) - hit[\at] }, t: k / 16, note: 0, vel: hit[\vel]) } }
}
