// Mixer: one channel strip per stem (thin/high-pass, master, reverb send), effect returns per orbit, master.
// Signal flow (node order): sources → strips → returns → master → hardware out.
// Levels are linear like the Strudel faders; the master has a trim and a limiter (ceiling -1 dBFS) as the last link.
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

// Delay return of one orbit (superdough's feedback delay: y = x(t − T) + feedback × y(t − T)), into the master
~ce.defs[\ce_delay] = SynthDef(\ce_delay, { |in, out, time = 0.36, feedback = 0.2|
	// A new echo time does not jump (that clicks and smears the tail): two delay lines, both always fed; the
	// silent one takes the new time and is faded in over 60 ms while the other fades out (equal power).
	var x = In.ar(in, 2), ch = Changed.kr(time) + Impulse.kr(0), sel = PulseCount.kr(ch) % 2;
	var tA = Latch.kr(time, ch * sel), tB = Latch.kr(time, (ch * (1 - sel)) + Impulse.kr(0));
	var fb = Lag.kr(feedback.clip(0.001, 0.98), 0.05);
	var line = { |t| CombL.ar(x, 2, t, t * log(0.001) / log(fb)) };
	Out.ar(out, XFade2.ar(line.(tB), line.(tA), Lag.kr(sel, 0.06) * 2 - 1));
});

// Reverb return of one orbit: convolution with the impulse response Strudel's orbit reverb has for that room size
// (measured from superdough, tools/sc-port/reverb-ir.mjs). irL / irR: PartConv spectral buffers.
// PartConv answers fftSize / 2 − blockSize samples late (2048: 20 ms). So the IR is split: its head (those samples)
// with fftSize = 2 × blockSize (no delay), the rest with 2048, whose delay is exactly the head's length: no pre-delay.
~ce.defs[\ce_reverb] = SynthDef(\ce_reverb, { |in, out, headL, headR, tailL, tailR, headSize = 128, tailSize = 2048|
	var sig = In.ar(in, 2);
	Out.ar(out, [PartConv.ar(sig[0], headSize, headL) + PartConv.ar(sig[0], tailSize, tailL),
		PartConv.ar(sig[1], headSize, headR) + PartConv.ar(sig[1], tailSize, tailR)]);
});

// A macro's one-shot (macros.scd, hit): a 2-channel buffer straight to the master, a share of it into an orbit's reverb.
~ce.defs[\ce_hit] = SynthDef(\ce_hit, { |out, buf, amp = 0.5, room, roomAmp = 0|
	var sig = PlayBuf.ar(2, buf, BufRateScale.ir(buf), doneAction: 2) * amp;
	OffsetOut.ar(out, sig);
	OffsetOut.ar(room, sig * roomAmp);
});

// Master: trim, limiter (ceiling -1 dBFS, should hardly work), hardware out 1/2.
~ce.defs[\ce_master] = SynthDef(\ce_master, { |in, out = 0, trimDb = 0, limit = 1|
	var sig = In.ar(in, 2) * trimDb.dbamp;
	sig = Select.ar(limit > 0, [sig, Limiter.ar(sig, -1.dbamp, 0.005)]);
	Out.ar(out, sig);
});
)
