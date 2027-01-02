#!/usr/bin/env python3
"""Compare one-shots: a reference (usually a sample) against a candidate (usually a SuperCollider render).

usage (in tools/):  sc-port/.venv/bin/python sound-compare/compare.py <pairs.json> <out-dir>

pairs.json: { "title": "...", "pairs": [ { "label": "Kick", "reference": "a.wav", "candidate": "b.wav" }, ... ] }
A relative path is looked up next to pairs.json first, then from the repository root.

For each pair both sounds are made comparable first: mono, 48 kHz, start at the onset (the first moment the sound
gets within 30 dB of its peak), same loudness (-18 LUFS, or the same RMS for very short sounds). Then it measures:
  - attack: onset to the loudest moment (ms)
  - decay -20 / -40: loudest moment until the level is 20 / 40 dB lower (ms)
  - centroid: the spectrum's centre of mass (Hz), a rough "brightness"
  - env diff: mean distance between the two loudness curves (dB) while either is audible
  - spec diff: mean distance between the two average spectra in sixth-octave bands (dB)
  - stft diff: multi-resolution STFT distance (mean absolute log-magnitude difference over three window sizes),
    the usual measure in sound-matching research; 0 = identical
  - spec shift: Wasserstein distance between the two spectra as distributions over log frequency (octaves): how far
    the energy has to move, e.g. 0.5 = the candidate's energy sits about half an octave away on average
Numbers only point the ears somewhere; the decision is made by listening (see report.html, blind mode).

Writes <out-dir>/report.html (players, plots, numbers), results.json, and audio/ (the loudness-matched copies
the report plays).
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly, stft
from scipy.stats import wasserstein_distance

try:
    import pyloudnorm
except ImportError:  # loudness falls back to RMS
    pyloudnorm = None

SR = 48000
TARGET_LUFS = -18.0
ROOT = Path(__file__).resolve().parent.parent.parent


# ---------- loading and preparing ----------

def resolve(path, base):
    p = Path(path)
    if p.is_absolute():
        return p
    for cand in (base / p, ROOT / p):
        if cand.exists():
            return cand
    raise FileNotFoundError(f"not found: {path} (looked in {base} and {ROOT})")


def load(path):
    x, sr = sf.read(str(path), always_2d=True, dtype="float64")
    x = x.mean(axis=1)
    if sr != SR:
        g = math.gcd(int(sr), SR)
        x = resample_poly(x, SR // g, int(sr) // g)
    return x


def envelope_db(x, hop_ms=2.0, win_ms=10.0):
    """Level curve: RMS over a 10 ms window, one value every 2 ms (long enough to be smooth on a 40 Hz kick)."""
    hop = max(1, int(SR * hop_ms / 1000))
    win = max(hop, int(SR * win_ms / 1000))
    if len(x) < win:
        return np.array([-120.0])
    power = np.convolve(x ** 2, np.ones(win) / win, mode="valid")
    rms = np.sqrt(np.maximum(power[::hop], 0))
    return 20 * np.log10(np.maximum(rms, 1e-6))


def trim_to_onset(x, thresh_db=-30.0, pre_ms=2.0):
    peak = np.max(np.abs(x)) if len(x) else 0.0
    if peak <= 0:
        return x
    idx = np.argmax(np.abs(x) >= peak * 10 ** (thresh_db / 20))
    start = max(0, idx - int(SR * pre_ms / 1000))
    return x[start:]


def loudness_match(x):
    padded = np.concatenate([x, np.zeros(max(0, int(0.5 * SR) - len(x)))])
    lufs = -np.inf
    if pyloudnorm is not None:
        try:
            lufs = pyloudnorm.Meter(SR).integrated_loudness(padded)
        except ValueError:
            lufs = -np.inf
    if np.isfinite(lufs):
        return x * 10 ** ((TARGET_LUFS - lufs) / 20), "lufs"
    rms = np.sqrt(np.mean(x ** 2)) if len(x) else 0.0
    if rms <= 0:
        return x, "silent"
    return x * (10 ** (TARGET_LUFS / 20) / rms), "rms"


# ---------- measuring ----------

def band_edges(lo=20.0, hi=20000.0, per_octave=6):
    n = int(round(math.log2(hi / lo) * per_octave))
    return lo * 2 ** (np.arange(n + 1) / per_octave)


def band_spectrum(x, max_s=0.5):
    seg = x[: int(SR * max_s)]
    n_fft = 8192
    seg = np.concatenate([seg, np.zeros(max(0, n_fft - len(seg)))])
    _, _, Z = stft(seg, fs=SR, nperseg=n_fft, noverlap=n_fft * 3 // 4, boundary=None, padded=True)
    power = (np.abs(Z) ** 2).mean(axis=1)
    freqs = np.fft.rfftfreq(n_fft, 1 / SR)
    edges = band_edges()
    centres = np.sqrt(edges[:-1] * edges[1:])
    # power per hertz in each band (the mean of its FFT bins; a band narrower than one bin takes the nearest bin),
    # so white noise looks flat; band energy (for the spectral shift) = density x band width
    density = np.array([power[(freqs >= a) & (freqs < b)].mean() if ((freqs >= a) & (freqs < b)).any()
                        else power[np.argmin(np.abs(freqs - c))] for a, b, c in zip(edges[:-1], edges[1:], centres)])
    return centres, density, density * np.diff(edges)


def centroid(x, max_s=0.5):
    seg = x[: int(SR * max_s)]
    if len(seg) < 64:
        return 0.0
    spec = np.abs(np.fft.rfft(seg * np.hanning(len(seg)))) ** 2
    freqs = np.fft.rfftfreq(len(seg), 1 / SR)
    return float((freqs * spec).sum() / max(spec.sum(), 1e-20))


def times(env, hop_ms=2.0):
    peak_i = int(np.argmax(env))
    peak = env[peak_i]

    def fall(db):
        after = np.nonzero(env[peak_i:] <= peak - db)[0]
        return float(after[0] * hop_ms) if len(after) else float((len(env) - peak_i) * hop_ms)

    return {"attack_ms": peak_i * hop_ms, "decay20_ms": fall(20), "decay40_ms": fall(40)}


def mrstft(a, b, floor_db=-80.0):
    """Multi-resolution STFT distance: mean |log A - log B| over three window sizes, counted only where either
    sound is within 80 dB of the louder one's maximum (so shared silence does not make two sounds look alike)."""
    n = max(len(a), len(b))
    a = np.concatenate([a, np.zeros(n - len(a))])
    b = np.concatenate([b, np.zeros(n - len(b))])
    out = []
    for n_fft in (256, 1024, 4096):
        if n < n_fft:
            continue
        _, _, A = stft(a, fs=SR, nperseg=n_fft, noverlap=n_fft * 3 // 4)
        _, _, B = stft(b, fs=SR, nperseg=n_fft, noverlap=n_fft * 3 // 4)
        A, B = np.abs(A), np.abs(B)
        floor = max(A.max(), B.max()) * 10 ** (floor_db / 20)
        mask = (A > floor) | (B > floor)
        if not mask.any():
            continue
        la, lb = np.log(np.maximum(A, floor)), np.log(np.maximum(B, floor))
        out.append(float(np.mean(np.abs(la - lb)[mask])))
    return float(np.mean(out)) if out else float("nan")


def compare(ref, cand):
    env_r, env_c = envelope_db(ref), envelope_db(cand)
    n = max(len(env_r), len(env_c))
    pad = lambda e: np.concatenate([e, np.full(n - len(e), -120.0)])
    er, ec = pad(env_r), pad(env_c)
    audible = (er > -60) | (ec > -60)
    env_diff = float(np.mean(np.abs(np.maximum(er, -60) - np.maximum(ec, -60))[audible])) if audible.any() else 0.0
    centres, br, energy_r = band_spectrum(ref)
    _, bc, energy_c = band_spectrum(cand)
    db_r = 10 * np.log10(np.maximum(br, 1e-12))
    db_c = 10 * np.log10(np.maximum(bc, 1e-12))
    loud = (db_r > db_r.max() - 60) | (db_c > db_c.max() - 60)
    spec_diff = float(np.mean(np.abs(db_r - db_c)[loud]))
    octaves = np.log2(centres / 1000.0)
    shift = float(wasserstein_distance(octaves, octaves, u_weights=energy_r + 1e-20, v_weights=energy_c + 1e-20))
    return {
        "reference": {**times(env_r), "centroid_hz": centroid(ref), "length_ms": len(ref) / SR * 1000},
        "candidate": {**times(env_c), "centroid_hz": centroid(cand), "length_ms": len(cand) / SR * 1000},
        "env_diff_db": env_diff,
        "spec_diff_db": spec_diff,
        "stft_diff": mrstft(ref, cand),
        "spec_shift_oct": shift,
        "plots": {"env_ref": env_r.tolist(), "env_cand": env_c.tolist(),
                  "freqs": centres.tolist(), "spec_ref": db_r.tolist(), "spec_cand": db_c.tolist()},
    }


# ---------- report ----------

def polyline(xs, ys, x0, x1, y0, y1, w, h, log_x=False):
    pts = []
    for x, y in zip(xs, ys):
        if log_x:
            fx = (math.log10(x) - math.log10(x0)) / (math.log10(x1) - math.log10(x0))
        else:
            fx = (x - x0) / (x1 - x0)
        fy = (min(max(y, y0), y1) - y0) / (y1 - y0)
        pts.append(f"{fx * w:.1f},{(1 - fy) * h:.1f}")
    return " ".join(pts)


def time_ticks(xmax, width=420, min_px=45):
    ticks, last = [], -1e9
    for t in (10, 20, 50, 100, 200, 500, 1000, 2000, 5000):
        x = t / xmax * width
        if t < xmax and x - last >= min_px:
            ticks.append((t, f"{t} ms"))
            last = x
    return ticks


def svg_plot(series, x0, x1, y0, y1, xlabel, log_x=False, ticks=()):
    w, h = 420, 150
    lines = "".join(
        f'<polyline fill="none" stroke="{c}" stroke-width="1.5" points="{polyline(xs, ys, x0, x1, y0, y1, w, h, log_x)}"/>'
        for xs, ys, c in series)
    tick_svg = ""
    for t, label in ticks:
        fx = ((math.log10(t) - math.log10(x0)) / (math.log10(x1) - math.log10(x0))) if log_x else (t - x0) / (x1 - x0)
        tick_svg += (f'<line x1="{fx * w:.1f}" y1="0" x2="{fx * w:.1f}" y2="{h}" stroke="#2C2C2A"/>'
                     f'<text x="{fx * w + 2:.1f}" y="{h - 3}" fill="#5F5E5A" font-size="9">{label}</text>')
    return (f'<svg viewBox="0 0 {w} {h}" width="{w}" height="{h}">'
            f'<rect width="{w}" height="{h}" fill="#141414"/>{tick_svg}{lines}'
            f'<text x="4" y="11" fill="#5F5E5A" font-size="9">{xlabel}</text></svg>')


def write_report(title, results, out):
    ref_c, cand_c = "#F1EFE8", "#1d9e75"
    blocks = []
    for i, r in enumerate(results):
        p = r["plots"]
        hop = 2.0
        n = max(len(p["env_ref"]), len(p["env_cand"]))
        xs_r = [k * hop for k in range(len(p["env_ref"]))]
        xs_c = [k * hop for k in range(len(p["env_cand"]))]
        xmax = max(n * hop, 10)
        env = svg_plot([(xs_r, p["env_ref"], ref_c), (xs_c, p["env_cand"], cand_c)], 0, xmax, -70, 0,
                       "level (db) over time (ms)",
                       ticks=time_ticks(xmax))
        spec = svg_plot([(p["freqs"], p["spec_ref"], ref_c), (p["freqs"], p["spec_cand"], cand_c)], 20, 20000,
                        max(max(p["spec_ref"]), max(p["spec_cand"])) - 70,
                        max(max(p["spec_ref"]), max(p["spec_cand"])) + 3,
                        "spectrum (db) over frequency", log_x=True,
                        ticks=[(f, l) for f, l in ((100, "100"), (1000, "1k"), (10000, "10k"))])
        a, b = r["reference"], r["candidate"]
        row = lambda name, k, unit, fmt="{:.0f}": (
            f"<tr><td>{name}</td><td>{fmt.format(a[k])} {unit}</td><td>{fmt.format(b[k])} {unit}</td></tr>")
        blocks.append(f"""
<section class="pair" data-i="{i}">
  <h2>{r['label']}</h2>
  <div class="files">reference: {r['reference_file']}<br>candidate: {r['candidate_file']}</div>
  <div class="players">
    <div><span class="tag" data-slot="0">reference</span><audio controls preload="auto" src="audio/{i:02d}-ref.wav"></audio></div>
    <div><span class="tag" data-slot="1">candidate</span><audio controls preload="auto" src="audio/{i:02d}-cand.wav"></audio></div>
    <button class="reveal">reveal</button>
  </div>
  <div class="plots">{env}{spec}</div>
  <table>
    <tr><th></th><th class="ref">reference</th><th class="cand">candidate</th></tr>
    {row("attack", "attack_ms", "ms")}{row("decay -20 db", "decay20_ms", "ms")}{row("decay -40 db", "decay40_ms", "ms")}
    {row("centroid", "centroid_hz", "hz")}
  </table>
  <div class="dist">env diff {r['env_diff_db']:.1f} db · spec diff {r['spec_diff_db']:.1f} db ·
    stft diff {r['stft_diff']:.2f} · spec shift {r['spec_shift_oct']:.2f} oct · loudness by {r['match']}</div>
</section>""")
    html = f"""<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{title}</title>
<style>
body{{background:#0b0b0b;color:#F1EFE8;font:13px/1.5 ui-monospace,Menlo,monospace;margin:24px;max-width:960px}}
h1{{font-size:16px;font-weight:normal}} h2{{font-size:14px;font-weight:normal;margin:0 0 4px}}
.pair{{border-top:1px solid #2C2C2A;padding:16px 0}} .files{{color:#5F5E5A;font-size:11px;margin-bottom:8px}}
.players{{display:flex;gap:16px;align-items:center;flex-wrap:wrap}} .reveal{{order:3}} .players div{{display:flex;flex-direction:column}}
.tag{{color:#5F5E5A}} .plots{{display:flex;gap:12px;margin:10px 0;flex-wrap:wrap}}
table{{border-collapse:collapse}} td,th{{padding:2px 12px 2px 0;text-align:left;font-weight:normal}}
th.ref{{color:{ref_c}}} th.cand{{color:{cand_c}}} .dist{{color:#5F5E5A;margin-top:6px}}
button{{background:#2C2C2A;color:#F1EFE8;border:0;padding:4px 10px;font:inherit;cursor:pointer}}
.blind .plots,.blind table,.blind .dist,.blind .files{{display:none}}
</style></head><body>
<h1>{title}</h1>
<p>Same loudness, aligned at the onset. White = reference, green = candidate.
<button id="blind">blind mode</button> hides plots and names and shuffles the two players: listen first, then reveal.</p>
{''.join(blocks)}
<script>
// blind mode: per pair the two players swap places at random and are called x and y; reveal shows the names
const names = p => p.querySelectorAll('.tag').forEach(t => t.textContent = t.dataset.slot === '0' ? 'reference' : 'candidate');
document.getElementById('blind').onclick = () => {{
  const on = document.body.classList.toggle('blind');
  document.querySelectorAll('.pair').forEach(p => {{
    const boxes = p.querySelectorAll('.players > div'), swap = on && Math.random() < 0.5;
    boxes[0].style.order = swap ? 2 : 0; boxes[1].style.order = 1;
    if (on) {{ boxes[0].querySelector('.tag').textContent = swap ? 'y' : 'x'; boxes[1].querySelector('.tag').textContent = swap ? 'x' : 'y'; }}
    else names(p);
  }});
}};
document.querySelectorAll('.reveal').forEach(b => b.onclick = () => names(b.closest('.pair')));
</script></body></html>"""
    (out / "report.html").write_text(html, encoding="utf-8")


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(2)
    pairs_file, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    spec = json.loads(pairs_file.read_text())
    (out / "audio").mkdir(parents=True, exist_ok=True)
    results = []
    for i, pair in enumerate(spec["pairs"]):
        ref_path = resolve(pair["reference"], pairs_file.parent)
        cand_path = resolve(pair["candidate"], pairs_file.parent)
        ref, m1 = loudness_match(trim_to_onset(load(ref_path)))
        cand, m2 = loudness_match(trim_to_onset(load(cand_path)))
        peak = max(np.max(np.abs(ref)), np.max(np.abs(cand)), 1e-9)
        if peak > 0.99:  # both scaled by the same amount: their loudness stays equal
            ref, cand = ref * 0.99 / peak, cand * 0.99 / peak
        n = max(len(ref), len(cand))  # same length: the players' durations do not give blind mode away
        sf.write(out / "audio" / f"{i:02d}-ref.wav", np.pad(ref, (0, n - len(ref))), SR, subtype="PCM_24")
        sf.write(out / "audio" / f"{i:02d}-cand.wav", np.pad(cand, (0, n - len(cand))), SR, subtype="PCM_24")
        r = compare(ref, cand)
        r.update(label=pair.get("label", f"pair {i + 1}"), reference_file=str(pair["reference"]),
                 candidate_file=str(pair["candidate"]), match=m1 if m1 == m2 else f"{m1}/{m2}")
        results.append(r)
        print(f"{r['label']}: env {r['env_diff_db']:.1f} dB, spec {r['spec_diff_db']:.1f} dB, "
              f"stft {r['stft_diff']:.2f}, shift {r['spec_shift_oct']:.2f} oct")
    (out / "results.json").write_text(json.dumps(
        [{k: v for k, v in r.items() if k != "plots"} for r in results], indent=2))
    write_report(spec.get("title", "Sound comparison"), results, out)
    print(f"report: {out / 'report.html'}")


if __name__ == "__main__":
    main()
