// CeSvf: the two filters of the drum bus, stereo: a 24 dB low-pass, then a 24 dB high-pass, each of two state-variable filters in
// a row. The state-variable filter is the trapezoidal one as published by Andrew Simper (Cytomic, "Linear Trapezoidal Integrated SVF")
// and Vadim Zavalishin ("The Art of VA Filter Design"): its memory is the charge of the two capacitors, so moving the cutoff
// neither adds nor takes energy and a fast sweep does not jump. Written for this project.
//
// in: left, right (audio), low-pass Hz, its second stage's damping (1 / Q), high-pass Hz, its second stage's damping, warm
// warm: how much a loud sound at the cutoff damps the resonance (0 = a linear filter)
#include "SC_PlugIn.h"
#include <cmath>

static InterfaceTable* ft;

struct Stage { double a, b; };
// a control value, moved in a straight line to where it is at the end of the block
struct Ramp { double now, step; };

struct CeSvf : Unit { Stage s[2][4]; double g[2], k[2]; };

// the first stage of a 24 dB Butterworth filter
static const double first = 1.8477590650225735;

static inline double warp(Unit* unit, float hz) {
    // next to nothing = a high-pass that lets everything through
    const double top = 0.49 * SAMPLERATE, f = hz < 0.01 ? 0.01 : (hz > top ? top : hz);   // NaN: top
    return std::tan(3.14159265358979323846 * f * SAMPLEDUR);
}

static inline double tick(Stage& s, double x, double g, double k, double warm, bool high) {
    k += warm * s.a * s.a;
    const double a1 = 1 / (1 + g * (g + k)), v3 = x - s.b;
    const double v1 = a1 * (s.a + g * v3), v2 = s.b + g * v1;
    s.a = 2 * v1 - s.a;
    s.b = 2 * v2 - s.b;
    return high ? x - k * v1 - v2 : v2;
}

static void CeSvf_next(CeSvf* unit, int n) {
    Ramp g[2], k[2];
    for (int f = 0; f < 2; ++f) {
        const double gEnd = warp(unit, IN0(2 + 2 * f)), kEnd = IN0(3 + 2 * f);
        g[f] = { unit->g[f], (gEnd - unit->g[f]) / n }; k[f] = { unit->k[f], (kEnd - unit->k[f]) / n };
        unit->g[f] = gEnd; unit->k[f] = kEnd;
    }
    const double warm = IN0(6);
    for (int c = 0; c < 2; ++c) {
        const float* in = IN(c);
        float* out = OUT(c);
        Stage s[4]; for (int i = 0; i < 4; ++i) s[i] = unit->s[c][i];
        for (int i = 0; i < n; ++i) {
            const double t = i + 1;
            double x = in[i];
            for (int f = 0; f < 2; ++f) {
                const double gg = g[f].now + g[f].step * t, kk = k[f].now + k[f].step * t;
                x = tick(s[2 * f], x, gg, first, 0, f == 1);
                x = tick(s[2 * f + 1], x, gg, kk, warm, f == 1);
            }
            out[i] = (float)x;
        }
        for (int i = 0; i < 4; ++i) unit->s[c][i] = s[i];
        // a bad input must not silence the drums for the rest of the set
        if (!std::isfinite(s[0].b + s[1].b + s[2].b + s[3].b + s[0].a + s[1].a + s[2].a + s[3].a)) {
            for (int i = 0; i < 4; ++i) unit->s[c][i] = Stage();
            for (int i = 0; i < n; ++i) out[i] = 0;
        }
    }
}

static void CeSvf_Ctor(CeSvf* unit) {
    for (int c = 0; c < 2; ++c) for (int i = 0; i < 4; ++i) unit->s[c][i] = Stage();
    for (int f = 0; f < 2; ++f) { unit->g[f] = warp(unit, IN0(2 + 2 * f)); unit->k[f] = IN0(3 + 2 * f); }
    if (INRATE(0) == calc_FullRate && INRATE(1) == calc_FullRate) { SETCALC(CeSvf_next); } else { SETCALC(ClearUnitOutputs); }
    OUT0(0) = 0; OUT0(1) = 0;
}

PluginLoad(CeSvf) {
    ft = inTable;
    DefineSimpleCantAliasUnit(CeSvf);
}
