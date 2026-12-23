// The opus strings of the pad synth (opus-strings-synth.scd) for a pad of their own (021): heard without Tension, which
// takes them from half to full.
(
var strings = (thisProcess.nowExecutingPath.dirname +/+ "opus-strings-synth.scd").load;
strings[\maps] = (trim: (ccs: [\tension], fn: { |t| 0.7 * (0.5 + (0.5 * (t / 0.7).clip(0, 1))) }));
strings
)
