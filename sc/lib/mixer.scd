// Mixer: one channel strip per stem (thin/high-pass, master, reverb send), effect returns per orbit, master.
// Signal flow (node order): sources → strips → returns → master → hardware out.
// Levels are linear like the Strudel faders; the master has a trim and a limiter (ceiling -1 dBFS) as the last link.
// Club safety (PLAN-SOUND-QUALITY 2.7): the reverb and delay inputs are high-passed (fxLowCut, so kick, sub and bass
// put no stereo energy into the sub range); the master guards against invalid values, cuts below ~25 Hz and is mono
// below ~100 Hz. ~ce.safety = 0 switches all of it off, fxLowCut = 0 only the effect high-pass (a load reads both: A/B).
(
// Global column: derived factors the sounds and strips read (same formulas as the Strudel tracks)
//   tone = fog factor × tension opening (every low-pass), fogF = fog only (hats, clap: "high" stems),
//   thinF = factor on every high-pass (Thin)
~ce.defs[\ce_global] = SynthDef(\ce_global, { |fog = 0, thin = 0, tension = 0, toneOut, fogOut, thinOut|
	var f = 0.06 ** fog;
	Out.kr(toneOut, f * (1 + (1.5 * tension)));
	Out.kr(fogOut, f);
	Out.kr(thinOut, (1 / 0.06) ** thin);
});

// Channel strip. hpOwn: the sound's own high-pass (Hz), 0 = none. Thin multiplies it (a sound without one starts
// at 30 Hz); Thin at 0 adds no filter at all (the filter fades in over the first 2 % of the knob).
// WebAudio biquads (Strudel) take Q in dB: Q 1 dB → rq = 1 / 10^(1/20).
// level: a lane's crossfade level (acts at once); the fader itself acts per note (post, see ~ce.noteLevel).
// trim: the stem's own gain (a number or a mapped bus), on top of level × master.
// thinOn 0: the stem's voices do Thin themselves (per note, sd voices). Delay send (Strudel bus()): echo × 2 ×
// space, at most 0.9, or Tension's echo (0 → 0.45 over the first half of the knob) where that is larger; delayOn 0
// for dry stems (Strudel dryBus: kick, sub, bass). tEchoAmt: Tension's echo at half the knob (0.45 in most tracks; a
// track sets its own with tensionEchoAmt); tRoomAmt: how far Tension opens the room towards 0.95 (1 = all the way).
// A stem column's Strip page (stempages.scd): sThin (its own Thin, also where the voices do the global one), sPan
// (0.5 = as it is), sEcho (an echo send of its own, where the orbit has an echo: echoAvail 1). mute: mute and solo
// (0 or 1, stemtrack.scd), ramped like the level. gRoom, gEcho: a track's global Space and Delay knobs (0 = as is):
// every strip that takes Tension sends into the track's global orbit (gRoomOut: its hall, gEchoOut: its echo; gOn 1).
~ce.defs[\ce_strip] = SynthDef(\ce_strip, { |in, out, level = 0, master = 0, trim = 1, thinF = 1, hpOwn = 0, thinOn = 1,
	space = 0, tension = 0, roomOut, roomOn = 1, delayOut, delayOn = 0, echo = 0, rDirect = -1, dDirect = -1, tEchoOn = 1,
	tEchoAmt = 0.45, tRoomAmt = 1, mute = 1, sThin = 0, sPan = 0.5, sEcho = 0, echoAvail = 0, gRoom = 0, gEcho = 0, gRoomOut = 0, gEchoOut = 0, gOn = 0, crush = 0|
	var own = Lag.kr((1 / 0.06) ** sThin, 0.02), sig = In.ar(in, 2), pan, steps = 2 ** (12 - (10 * crush));
	var f = Select.kr(thinOn > 0, [own, Lag.kr(thinF, 0.02) * own]), base = hpOwn.max(30) * (hpOwn <= 0) + (hpOwn * (hpOwn > 0));
	var cut = (base * f).min(5000).max(base);
	var hp = ~ce.hpf(sig, cut, 1 / (10 ** (1/20)));
	var mix = ((f - 1) / 0.02).clip(0, 1).max(hpOwn > 0);
	// room: 0.9 × space (lab columns: their own amount from a state bus), Tension opens it up to 0.95
	var r = Select.kr(rDirect >= 0, [0.9 * space, rDirect]), room = Lag.kr(r + ((0.95 - r) * (tension * tRoomAmt)), 0.02) * roomOn;
	var dbase = Select.kr(dDirect >= 0, [(echo * 2 * space).min(0.9), dDirect]);
	var dsend = Lag.kr(dbase.max((tension / 0.5).clip(0, 1) * tEchoAmt * tEchoOn), 0.02) * delayOn;   // tEchoOn 0: no Tension echo
	sig = Select.ar(crush > 0, [sig, Latch.ar((sig * steps).round / steps, Impulse.ar(SampleRate.ir / (1 + (23 * crush))))]);
	sig = Select.ar((thinOn > 0) + (sThin > 0) > 0, [sig, XFade2.ar(sig, hp, mix * 2 - 1)]);
	sig = sig * Lag.kr(level * master * trim * mute, 0.02);
	pan = Lag.kr(sPan * 2 - 1, 0.02);
	sig = [sig[0] * (1 - pan).min(1), sig[1] * (1 + pan).min(1)];   // 0.5: both sides as they are (no pan law)
	Out.ar(out, sig);
	Out.ar(roomOut, sig * room);
	Out.ar(delayOut, sig * dsend.max(Lag.kr(sEcho * 0.9, 0.02) * echoAvail));
	Out.ar(gRoomOut, sig * Lag.kr(gRoom * gOn, 0.02));
	Out.ar(gEchoOut, sig * Lag.kr(0.8 * gEcho * gOn, 0.02));
});

// High-pass on an effect input (2-pole Butterworth), lowCut <= 0: the input as it is
~ce.fxHp = { |self, sig, lowCut| Select.ar(lowCut > 0, [sig, self.hpf(sig, lowCut.max(10), 2.sqrt)]) };
// the effect high-pass a load sets (setup.scd): fxLowCut with safety on, else none
~ce.fxCut = { |self| if((self.safety ? 1) > 0) { self.fxLowCut ? 150 } { 0 } };

// Delay return of one orbit (superdough's feedback delay: y = x(t − T) + feedback × y(t − T)), into the master
// lowCut: high-pass (Hz) on the input, 0 = none (club safety, see the top).
~ce.defs[\ce_delay] = SynthDef(\ce_delay, { |in, out, time = 0.36, feedback = 0.2, lowCut = 0|
	// A new echo time does not jump (that clicks and smears the tail): two delay lines, both always fed; the
	// silent one takes the new time and is faded in over 60 ms while the other fades out (equal power).
	var x = ~ce.fxHp(In.ar(in, 2), lowCut), ch = Changed.kr(time) + Impulse.kr(0), sel = PulseCount.kr(ch) % 2;
	var tA = Latch.kr(time, ch * sel), tB = Latch.kr(time, (ch * (1 - sel)) + Impulse.kr(0));
	var fb = Lag.kr(feedback.clip(0.001, 0.98), 0.05);
	var line = { |t| CombL.ar(x, 2, t, t * log(0.001) / log(fb)) };
	Out.ar(out, XFade2.ar(line.(tB), line.(tA), Lag.kr(sel, 0.06) * 2 - 1));
});

// Reverb return of one orbit: convolution with the impulse response Strudel's orbit reverb has for that room size
// (measured from superdough, tools/sc-port/reverb-ir.mjs). irL / irR: PartConv spectral buffers.
// PartConv answers fftSize / 2 − blockSize samples late (2048: 20 ms). So the IR is split: its head (those samples)
// with fftSize = 2 × blockSize, the rest with 2048, whose delay is exactly the head's length. Meant as no pre-delay,
// but the head never plays: PartConv needs fftSize ≥ 4 × blockSize ("PartConv Error: no spareblocks" on the server),
// so the first ~20 ms of every room are silent and act as a 20 ms pre-delay (docs/research/robustness.md, risk 5).
// lowCut: high-pass (Hz) on the input, 0 = none (club safety, see the top).
~ce.defs[\ce_reverb] = SynthDef(\ce_reverb, { |in, out, headL, headR, tailL, tailR, headSize = 128, tailSize = 2048,
	lowCut = 0|
	var sig = ~ce.fxHp(In.ar(in, 2), lowCut);
	Out.ar(out, [PartConv.ar(sig[0], headSize, headL) + PartConv.ar(sig[0], tailSize, tailL),
		PartConv.ar(sig[1], headSize, headR) + PartConv.ar(sig[1], tailSize, tailR)]);
});

// Algorithmic reverbs from sc3-plugins (A/B against the convolution above; a track picks one with reverb: "jp" /
// "nh", ~ce.reverbKind). Same in / out / lowCut as ce_reverb. rt60: the decay time (s) of the orbit's IR (measured,
// ~ce.reverbRt60); pre: pre-delay (s) on the input. Each is built only where its UGen is installed: the class is looked
// up by name (a plain JPverb in the code would not compile without the plugins). They live in ~ce.reverbDefs, not in
// ~ce.defs: prepare sends one only to a server whose track picks it (a server without the plugins gets no
// "UGen not installed" error, and a track with the default sends what it always sent).
~ce.reverbDefs = ();
// JPverb (Julian Parker, DEIND, sc3-plugins): Lexicon / Alesis-like, rich chorused tails, good on synths. size scales
// its delay lines (below 1 it sounds metallic, ~ce.reverbJpSize). Needs a bigger server memSize (engine.scd).
if(\JPverb.asClass.notNil) {
	~ce.reverbDefs[\ce_reverb_jp] = SynthDef(\ce_reverb_jp, { |in, out, rt60 = 1, size = 1, damp = 0.2, pre = 0.02, gain = 1,
		lowCut = 0|
		var sig = DelayN.ar(~ce.fxHp(In.ar(in, 2), lowCut), 0.1, pre.clip(0, 0.1));
		Out.ar(out, \JPverb.asClass.ar(sig, rt60, damp, size, 0.707, 0.1, 2, 0.8, 1, 0.7, 500, 3000) * gain);
	})
};
// NHHall (Nathan Ho, nh-ugens, MIT): a hall with RT60, stereo spread, low / high damping and slow modulation. No
// pre-delay of its own: a DelayN in front.
if(\NHHall.asClass.notNil) {
	~ce.reverbDefs[\ce_reverb_nh] = SynthDef(\ce_reverb_nh, { |in, out, rt60 = 1, pre = 0.02, gain = 1, lowCut = 0|
		var sig = DelayN.ar(~ce.fxHp(In.ar(in, 2), lowCut), 0.1, pre.clip(0, 0.1));
		Out.ar(out, \NHHall.asClass.ar(sig, rt60, 0.5, 200, 0.6, 4000, 0.5, 0.5, 0.5, 0.2, 0.3) * gain);
	})
};
// The reverb a track asks for (track.reverb: "ir" = the convolution, default; "jp"; "nh"), if its SynthDef was built;
// else the convolution, said in the post window and the status, and kept in reverbNote: prepare runs before the UI
// is up, so the engine sends the note to the player's event log after startUI (~ce.sendReverbNote).
~ce.reverbKind = { |self, track|
	var want = (track[\reverb] ? "ir").asString, def = (jp: \ce_reverb_jp, nh: \ce_reverb_nh)[want.asSymbol];
	var fallBack = { |note| note.warn; self.status("Reverb", note); self.reverbNote = note; \ir };
	self.reverbNote = nil;
	case
	{ want == "ir" } { \ir }
	{ def.isNil } { fallBack.("reverb '%' unknown (ir, jp, nh): convolution".format(want)) }
	{ self.reverbDefs[def].isNil } {
		fallBack.("reverb '%' needs sc3-plugins (%), not installed: convolution instead (sc/README.md)".format(want,
			(jp: "JPverb", nh: "NHHall")[want.asSymbol])) }
	{ want.asSymbol }
};
// the fallback note of the last prepare to the player's event log (call after startUI: before it nothing is sent)
~ce.sendReverbNote = { |self| self.reverbNote !? { |note| self.logEvent(\reverb, note) } };
// The room size of an orbit, read from its IR's file name (ir/orbit-<size>.wav → "1.6"), nil if it has none.
~ce.roomSize = { |self, o| var m = o[\ir].asString.findRegexp("orbit-([0-9.]+)\\.wav"); if(m.size > 1) { m[1][1] } };
// Level trim (dB) of an algorithmic reverb per room size, so the same Reverb send gives as much room as the IR:
// measured with pink noise through each return (tools/sc-port/reverb-ab.mjs, CI run 50495257299, 2026-12-19: the
// algorithmic return's wet loudness above the IR's, negated); other sizes: the mean of the four. Used when a track gives no
// reverbGain. The IR has no trim (its path is unchanged).
~ce.reverbTrim = (
	jp: Dictionary["1.6" -> -6.9, "4" -> -3.1, "2.6" -> -4.9, "6.5" -> -1.0, \mean -> -4.0],
	nh: Dictionary["1.6" -> -8.1, "4" -> -9.0, "2.6" -> -8.7, "6.5" -> -9.1, \mean -> -8.7]);
// The gain (dB) of orbit n's algorithmic return: track.reverbGain, a number (every orbit) or a dictionary by orbit
// number (a render scenario's per-room match); else the trim of its room size.
~ce.reverbGainDb = { |self, track, n, o|
	var g = track[\reverbGain], t = self.reverbTrim[self.reverb], size = self.roomSize(o);
	var trim = t !? { (size !? { t[size] }) ?? { t[\mean] } } ? 0;
	case
	{ g.isNil } { trim }
	{ g.isKindOf(Dictionary) } { (g[n] ?? { g[n.asString] } ?? { g[n.asString.asSymbol] }) !? (_.asFloat) ? trim }
	{ g.asFloat } };
// Decay time (s, RT60) of an orbit's IR from its room size: Strudel's IRs decay in 0.92 s per unit of size (Schroeder
// T20 × 3, measured from sc/samples/ir/orbit-*.wav: 0.6 → 0.55 s, 1.6 → 1.47 s, 4 → 3.69 s, 6.5 → 6.03 s).
// The size is read from the IR's file name (ir/orbit-<size>.wav); an orbit may give rt60 itself.
~ce.reverbRt60 = { |self, o| o[\rt60] ?? { self.roomSize(o) !? { |size| 0.92 * size.asFloat } ? 1.5 } };
// JPverb's size from the decay: 1 (no smaller, metallic) for short rooms, up to 3 for the 6 s hall.
~ce.reverbJpSize = { |self, rt60| rt60.linlin(1, 6, 1, 3) };

// Master: club safety (safety > 0), trim, limiter (ceiling -1 dBFS, should hardly work), hardware out 1/2.
// Safety, in this order: Sanitize first (an exploding filter's NaN / inf becomes silence before it reaches, and
// breaks, a filter here); a 25 Hz high-pass (2-pole Butterworth: rumble and DC offset out, a kick's body at
// 40-60 Hz stays); mono below 100 Hz (only the side signal, L - R, is high-passed, 4-pole: the low end of L and R
// becomes the same, the stereo image above stays).
~ce.defs[\ce_master] = SynthDef(\ce_master, { |in, out = 0, trimDb = 0, limit = 1, safety = 1, rumbleHz = 25,
	monoHz = 100|
	var sig = In.ar(in, 2) * trimDb.dbamp, safe, mid, side, bw = 2.sqrt;
	safe = Sanitize.ar(sig);
	safe = ~ce.hpf(safe, rumbleHz, bw);
	mid = (safe[0] + safe[1]) * 0.5;
	side = (safe[0] - safe[1]) * 0.5;
	side = ~ce.hpf(~ce.hpf(side, monoHz, bw), monoHz, bw);
	safe = [mid + side, mid - side];
	sig = Select.ar(safety > 0, [sig, safe]);
	sig = Select.ar(limit > 0, [sig, Limiter.ar(sig, -1.dbamp, 0.005)]);
	Out.ar(out, sig);
});
)
