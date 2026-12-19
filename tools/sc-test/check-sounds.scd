// Sound library check (npm run verify-sc, sc.test.mjs): every sc/sounds/<name>.scd loads and passes ~ce.checkSound.
// Prints one line per sound: OK, SKIP (a UGen class is not installed on this machine, e.g. sc3-plugins), WARN
// (stereo below ~120 Hz in a bass / sub / kick; a warning only) or FAIL (not in the library format).
// Only FAIL gives exit code 1. No server needed (the defs are only built).
// usage: sclang tools/sc-test/check-sounds.scd [<sound name> …]   (no names = every sound)
(
var root = thisProcess.nowExecutingPath.dirname.dirname.dirname, fails = 0, ce, names;
var only = thisProcess.argv.select { |a| a.endsWith(".scd").not and: { a.contains("/").not } };
SystemClock.sched(300, { "FAIL timeout after 300 s".postln; 1.exit });
ce = (root +/+ "sc/lib/ce.scd").load; ce.quiet = true; ce.uiOn = false;
names = (root +/+ "sc/sounds/*.scd").pathMatch.collect { |f| f.basename.splitext[0] };
if(only.notEmpty) { names = names.select { |n| only.includes(n) } };
names.do { |name|
	var missing = ce.missingUGens(name), snd, problems;
	if(missing.notEmpty) { "SKIP %: UGen % is not installed".format(name, missing.join(", ")).postln } {
		{
			snd = ce.loadSound(name);
			problems = ce.checkSound(snd, name);
			if(problems.notEmpty) { fails = fails + 1; "FAIL %: %".format(name, problems.join("; ")).postln } {
				ce.soundWarnings(snd).do { |m| "WARN %: %".format(name, m).postln };
				"OK %".format(name).postln
			}
		}.try { |err|
			// a wrapper whose base sound was skipped is skipped too
			if(err.errorString.contains("which is not installed")) { "SKIP %: %".format(name, err.errorString).postln } {
				fails = fails + 1; "FAIL %: %".format(name, err.errorString).postln }
		}
	}
};
"% sounds, % failed".format(names.size, fails).postln;
(fails > 0).if { 1.exit } { 0.exit };
)
