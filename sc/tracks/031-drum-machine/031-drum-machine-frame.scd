// Frame of the 031 drum machine (031-drum-machine.instrument, sc/lib/drummachine.scd): only what a track needs besides
// the drums: one room and one echo for all of them, and the CCs the drum machine drives (no controller sends them):
// 400 Fog, 401 Thin and 402 Tension (unused, 0), 403 LPF, 404 Comp, 405 HPF of the drum bus, 406 the kick's duck envelope.
// @mode 16 Drums
// @col 16:1 1 Kick
// @col 16:2 2 Low
// @col 16:3 3 Perc 1
// @col 16:4 4 Perc 2
// @col 16:5 5 Clap
// @col 16:6 6 Hats
// @col 16:7 7 Top
// @col 16:8 8 All
// @ctl g.k1 Reverb | every drum: dry ↔ reverb.
// @ctl g.k2 Delay | every drum: dry ↔ echo.
// @ctl g.k3 LPF | every drum: open ↔ dark.
// @ctl g.fader HPF | every drum: open ↔ thin.
// @ctl g.b1 Fill | held: clap and snare roll.
// @ctl g.b2 Break | held: kick and low end out.
(
var beat = 60 / 128, chord = ~ce.chordOf("A", "a1", "a3 c4 e4 a4", "a b c d e f g");
(
masterless: true,
surface: false,
global: (fog: 400, thin: 401, tension: 402),
ccStart: ().put(12, 0).put(400, 0).put(401, 0).put(402, 0).put(403, 0).put(404, 0).put(405, 0).put(406, 0),
aliases: ().putPairs((53..100).collect { |c| [c, c - 48] }.flatten),
// jp: the reverb is JPverb (reverbjp.scd); ir only plays where its plugin does not load. t60 and db: as long and as loud as the ir.
// Orbit 3 is the rumble's own room, part of its sound: unchanged
orbits: (1: (ir: "ir/orbit-1.6.wav", jp: (t60: 1.17, db: -5.8), delay: [0.75 * beat, 0.35]),
	3: (ir: "ir/orbit-2.6.wav", delay: [0.25 * beat, 0.45])),
chordAt: { |frame, track, bar| chord },
build: { |frame, track, ce| track[\uiChordAt] = { |t, bar| "" } },
uiHead: { |frame, track, ce| [] },
uiGlobal: { |frame, track, ce| (b1: ["Fill"], b2: ["Break"], b2on: ce.held(52)) }
)
)
