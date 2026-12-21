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
[\ce_strip, \ce_texture_strip, \ce_banked_strip].do { |name|
	~ce.defs[name] = SynthDef(name, { |in, out, level = 0, master = 0, trim = 1, thinF = 1, hpOwn = 0, thinOn = 1,
		space = 0, tension = 0, roomOut, roomOn = 1, delayOut, delayOn = 0, echo = 0, rDirect = -1, dDirect = -1, tEchoOn = 1,
		tEchoAmt = 0.45, tRoomAmt = 1, mute = 1, sThin = 0, sPan = 0.5, sEcho = 0, echoAvail = 0, gRoom = 0, gEcho = 0, gRoomOut = 0, gEchoOut = 0, gOn = 0, crush = 0|
		var own = Lag.kr((1 / 0.06) ** sThin, 0.02), sig = In.ar(in, 2), pan;
		var f = Select.kr(thinOn > 0, [own, Lag.kr(thinF, 0.02) * own]), base = hpOwn.max(30) * (hpOwn <= 0) + (hpOwn * (hpOwn > 0));
		var cut = (base * f).min(5000).max(base);
		var hp = ~ce.hpf(sig, cut, 1 / (10 ** (1/20)));
		var mix = ((f - 1) / 0.02).clip(0, 1).max(hpOwn > 0);
		// room: 0.9 × space (lab columns: their own amount from a state bus), Tension opens it up to 0.95
		var r = Select.kr(rDirect >= 0, [0.9 * space, rDirect]), room = Lag.kr(r + ((0.95 - r) * (tension * tRoomAmt)), 0.02) * roomOn;
		var dbase = Select.kr(dDirect >= 0, [(echo * 2 * space).min(0.9), dDirect]);
		var dsend = Lag.kr(dbase.max((tension / 0.5).clip(0, 1) * tEchoAmt * tEchoOn), 0.02) * delayOn;   // tEchoOn 0: no Tension echo
		if(name == \ce_strip) {
			var steps = 2 ** (12 - (10 * crush));
			sig = Select.ar(crush > 0, [sig, Latch.ar((sig * steps).round / steps, Impulse.ar(SampleRate.ir / (1 + (23 * crush))))]);
		};
		sig = Select.ar((thinOn > 0) + (sThin > 0) > 0, [sig, XFade2.ar(sig, hp, mix * 2 - 1)]);
		sig = sig * Lag.kr(level * master * trim * mute, 0.02);
		pan = Lag.kr(sPan * 2 - 1, 0.02);
		if(name != \ce_strip) {
			var depth = \panDepth.kr(0) * (\motionEnabled.kr(1) > 0);
			var rate = Lag.kr(\panRate.kr(0.33), 0.08), centre = Lag.kr(\panCentre.kr(0.5) * 2 - 1, 0.04);
			var target = \motionTarget.kr(0), motion = SinOsc.kr(rate);
			pan = (pan + centre + (motion * Lag.kr(depth * (target |==| 0), 0.04))).clip(-1, 1);
			sig = sig * (1 - ((0.5 - (0.5 * motion)) * Lag.kr(depth * (target |==| 1), 0.04)));
		};
		if(name == \ce_banked_strip) {
			var signals = In.kr(\bankBus.kr(0), 8).clump(2);
			var pans = Lag.kr(\bankPan.kr(0 ! 4), 0.035), levels = Lag.kr(\bankIntensity.kr(0 ! 4), 0.035);
			pan = (pan + Mix(signals.collect { |pair, i| pair[0] * pans[i] })).clip(-1, 1);
			sig = sig * (1 - Mix(signals.collect { |pair, i| 0.5 * ((levels[i].abs * pair[1]) - (levels[i] * pair[0])) }).clip(0, 1));
		};
		sig = [sig[0] * (1 - pan).min(1), sig[1] * (1 + pan).min(1)];   // 0.5: both sides as they are (no pan law)
		Out.ar(out, sig);
		Out.ar(roomOut, sig * room);
		Out.ar(delayOut, sig * dsend.max(Lag.kr(sEcho * 0.9, 0.02) * echoAvail));
		Out.ar(gRoomOut, sig * Lag.kr(gRoom * gOn, 0.02));
		Out.ar(gEchoOut, sig * Lag.kr(0.8 * gEcho * gOn, 0.02));
	});
};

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
// with fftSize = 2 × blockSize (no delay), the rest with 2048, whose delay is exactly the head's length: no pre-delay.
// lowCut: high-pass (Hz) on the input, 0 = none (club safety, see the top).
~ce.defs[\ce_reverb] = SynthDef(\ce_reverb, { |in, out, headL, headR, tailL, tailR, headSize = 128, tailSize = 2048,
	lowCut = 0|
	var sig = ~ce.fxHp(In.ar(in, 2), lowCut);
	Out.ar(out, [PartConv.ar(sig[0], headSize, headL) + PartConv.ar(sig[0], tailSize, tailL),
		PartConv.ar(sig[1], headSize, headR) + PartConv.ar(sig[1], tailSize, tailR)]);
});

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
