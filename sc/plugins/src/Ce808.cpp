// Ce808: the TR-808 bass drum as a SuperCollider UGen: one resonator that rings on and is struck, never cut or restarted, so a
// new hit meets what is still ringing.
//   inputs   strike (audio rate: one positive sample per hit, its size the accent, 0 to 1.5), tone (the 808's knob, 0 to 1),
//            pitch (1 = the original's 49.7 Hz), decay (seconds until 60 dB quieter)
// Origin: the model is BD808 (model.c, made by ChatGPT Codex for this project), fitted to 17 recordings of a real machine and
// checked on 7 others. Structure after Werner, Abel & Smith, DAFx 2014. Changed here: decay in seconds instead of the knob,
// pitch added. No recording of a roll exists, so how loud hits get on top of each other is an assumption (q43, drive, rail).
// Built by ../build.sh. SuperCollider code reaches it through lib/kick808ring.scd.
#include "SC_PlugIn.h"
#include <cmath>
using std::copysign; using std::exp; using std::fabs; using std::fmax; using std::fmin; using std::sqrt;

typedef struct {
    double x, y;                 /* scaled bridge midpoint and op-amp swing */
    double edge, pulse;          /* trigger feedthrough and retrigger charge */
    double hp1, hp2, lp, past;   /* output capacitors and FIR history */
    double strength;
    int age;
} Voice;

typedef struct {
    double w, retain, step, rail, edgeDecay, recharge, strike2;
    double slope, release, bias, hp, hpB, lp, level, ramp, fallFrac, switchFrac;
    int fallAt, switchAt;
} Coeff;

static double cubePositive(double x) {
    return x > 0 ? x*x*x : 0;
}

/* Smooth Q43 junction. Its width and conductance were fit to single hits. */
static double q43(double x) {
    double j = -x - 0.45084587;
    double r = .5*(j + sqrt(j*j + 0.0035405054));
    return 1.9542618*r*r/(r+0.37952355);
}

/* Control rate only. */
static Coeff controls(double tone, double seconds, double pitch, double fs) {
    Coeff c;
    c.bias = q43(0);
    double t = fmax(0, fmin(1, tone));
    double ms = fs * .001;
    /* Natural cubic spline for the tone time constant in ms. */
    double tau = 0.49080811 - 0.19934732*t - 2.37996780*t*t*t
               + 6.92693812*cubePositive(t-.25) - 6.77458875*cubePositive(t-.5)
               + 2.28823433*cubePositive(t-.75);
    double loss = 6.907755 / fmax(.05, fmin(6, seconds));   /* the time until 60 dB quieter */
    /* Subtract the small-signal loss already contributed by C39. */
    double damping = fmax(.2, loss - .0455/(2*0.033884989)) / fs;
    c.w = 6.283185307179586 * 49.665805 * fmax(.25, fmin(4, pitch)) / fs;
    c.retain = (1-damping)/(1+damping);
    c.step = c.w/(1+damping);
    c.rail = 1-exp(-6800/fs);
    c.slope = 1/(0.4755577*ms);
    c.release = exp(-1/(0.36025085*ms));
    c.edgeDecay = exp(-1/(0.12522627*ms));
    c.recharge = 1-exp(-1/(0.033884989*fs));
    c.strike2 = 0.6631154*(1+0.00029873062*loss);
    c.hp = 1-exp(-102.8276/fs);
    c.hpB = 1-exp(-58.386452/fs);
    c.lp = 1-exp(-1/(tau*ms));
    c.level = .47763/(1+.17*tau); /* recorded gain with 4 dB live headroom */
    c.ramp = 1/(0.50439263*ms);
    c.fallAt = (int)(0.9722763*ms);
    c.fallFrac = 0.9722763*ms - c.fallAt;
    c.switchAt = (int)(5.1892387*ms);
    c.switchFrac = 5.1892387*ms - c.switchAt;
    return c;
}

/* Zero-initialize the voice. A positive trigger is a one-sample event. */
static float tick(Voice *v, const Coeff *c, double trigger) {
    if (trigger > 0) {
        /* A second trigger during the gate only changes its voltage. */
        if (trigger > 1) {
            double over = trigger-1;
            trigger = 1 + over/(1+4*over);
        }
        double prior = v->age <= c->fallAt ? v->strength :
                       v->age == c->fallAt+1 ? c->fallFrac*v->strength : 0;
        double rise = trigger-prior;
        /* Continue the actual voltage on a rapid retrigger. */
        if (v->age > c->fallAt)
            v->edge *= 1-c->slope*(v->age-c->fallAt-c->fallFrac);
        v->age = 0;
        v->strength = trigger;
        v->y += 0.68013555*rise;
        v->edge += 0.24328017*rise;
    }

    /* Split the falling edge between the two adjacent sample times. */
    int i = v->age;
    if (i == c->fallAt || i == c->fallAt+1) {
        double a = v->strength * (i == c->fallAt ? 1-c->fallFrac : c->fallFrac);
        v->y -= 0.33067472*a;
        v->edge += 0.090694112*a;
    }

    /* Repeated-pole approximation to the bipolar discharge of the shaper. */
    double feed = v->edge;
    if (i > c->fallAt) feed *= 1-c->slope*(i-c->fallAt-c->fallFrac);
    double out = v->y + feed - v->hp1;
    v->hp1 += c->hp*out;
    out -= v->hp2;
    v->hp2 += c->hpB*out;
    double old = v->lp;
    v->lp += c->lp*(out-old);
    v->edge *= i < c->fallAt ? c->edgeDecay : c->release;

    /* Staggered bridge update. Q43 changes the foot current only. */
    v->x -= c->w*v->y;
    double force = 0, depth = 0;
    if (i <= c->switchAt) {
        /* Approximate Q43 drive relative to the instantaneous load.
           Partial conduction adds damping, never positive feedback. */
        double demand = v->x*v->x + .2025*v->y*v->y;
        double drive = .28*v->strength*v->strength;
        depth = demand > drive ? drive/demand : 1;
        double gate = i < c->fallAt ? 1 : (i == c->fallAt ? c->fallFrac : 0);
        double ramp = fmax(0, 1-(c->switchAt-i+c->switchFrac)*c->ramp);
        force = depth*(7.0725784*v->x - 12*(1-depth)*v->y)
              + v->strength*(0.16397474 + 1.8118637*gate + 0.56469438*ramp*ramp);
        if (i == c->switchAt) {
            v->pulse = c->strike2*v->strength + (1-depth)*v->pulse;
            force *= c->switchFrac;
            depth *= c->switchFrac;
        }
        ++v->age;
    }
    if (depth < 1) {
        double normal = v->x + v->pulse + (c->bias - q43(v->x));
        force += (1-depth)*normal;
    }
    v->pulse -= c->recharge*(v->pulse + .0455*v->x);
    v->y = c->retain*v->y + c->step*force;

    /* Finite op-amp swing. Dissipate excess inside the loop. */
    double excess = fabs(v->y) - 1.111;
    if (excess > 0) v->y -= copysign(c->rail*excess, v->y);
    /* Match the measured high-frequency roll-off of the leading edge. */
    double sample = 0.730944507*v->lp + 0.36163537*old - 0.092579876*v->past;
    v->past = old;
    return (float)(c->level*sample);
}

static InterfaceTable* ft;
struct Ce808 : Unit { Voice v; Coeff c; float tone, pitch, decay; };

static void Ce808_next(Ce808* unit, int n) {
    const float tone = IN0(1), pitch = IN0(2), decay = IN0(3);
    if (tone != unit->tone || pitch != unit->pitch || decay != unit->decay) {
        unit->tone = tone; unit->pitch = pitch; unit->decay = decay;
        unit->c = controls(tone, decay, pitch, SAMPLERATE);
    }
    const float* strike = IN(0);
    float* out = OUT(0);
    for (int i = 0; i < n; ++i) { const float s = strike[i]; out[i] = tick(&unit->v, &unit->c, s > 0 ? fmin(s, 1.5f) : 0); }
    /* a bad input must not silence the drum for the rest of the set */
    if (!std::isfinite(unit->v.y + unit->v.x + unit->v.lp)) { unit->v = Voice(); unit->v.age = unit->c.switchAt + 1; ClearUnitOutputs(unit, n); }
}

static void Ce808_Ctor(Ce808* unit) {
    unit->tone = IN0(1); unit->pitch = IN0(2); unit->decay = IN0(3);
    unit->c = controls(unit->tone, unit->decay, unit->pitch, SAMPLERATE);
    unit->v = Voice();
    unit->v.age = unit->c.switchAt + 1;
    if (INRATE(0) == calc_FullRate) { SETCALC(Ce808_next); } else { SETCALC(ClearUnitOutputs); }
    OUT0(0) = 0;
}

PluginLoad(Ce808) {
    ft = inTable;
    DefineSimpleCantAliasUnit(Ce808);
}
