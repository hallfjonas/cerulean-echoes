# Texture machine

A live instrument that is played on a Launchpad grid: eight layers side by side, each with a few variants that can
play together. It is the first step of a larger plan (several players, layers that react to each other); this page
describes what works now.

## What it is

`030-texture-machine` loads in the player like a live track (Live page, Record, takes). Instead of the Launch Control
view it shows its own view: a Launchpad X drawn on screen.

| Column | Layer | Variants (rows 1-6, from the top) |
|---|---|---|
| 1 | Low | kick, rumble, sub |
| 2 | Tops | congas, hats, accents, ticks |
| 3 | Bass | root bass |
| 4 | Lead | fm loop, blips |
| 5 | Stabs | pump pads, strings, saw stab, acid stab |
| 6 | Events | birds, dove, metal, clank, morse, glitch |
| 7 | Atmosphere | drone, shimmer, hiss, riser, sea wind, swirl |
| 8 | Global | (later) |

The sounds come from track 019 (its stems and its Launchkey pad voices) and two noise stems of track 007.

## How to play it

- Pick `030-texture-machine` in the track list and press Play.
- Click a pad to switch that variant on or off. Several variants of one column can play at once.
- A stem variant switches at the next bar (the pad flashes until then); a pad voice starts on the next bar.
- A lit pad plays, a dim pad is off. Rows 7 (freeze) and 8 (coupling) and the round buttons are shown but do nothing
  yet.
- Where you click inside a pad sets how hard you press it (low = soft). For the pad voices this sets their level.

A real Launchpad X works the same way: plug it in and the engine switches it to Programmer mode. The on-screen pads send
exactly the notes the device sends, so the hardware needs no extra setup.

The Launch Control XL 3 still plays the stems as in track 019 for now; its own layout for the texture machine comes in
the next step.

## Good to know

- The instrument file is `sc/tracks/030-texture-machine/030-texture-machine.instrument`: a stem track plus the list of
  columns and variants (`sc/lib/instrument.scd` explains the format). Its frame is a copy of 019's, so 019 is unchanged.
- The Launchpad driver is `sc/lib/launchpad-x.scd`; the view is `sc/ui/instrument.html`.
- `npm run verify-sc -- sc/tracks/030-texture-machine/030-texture-machine.instrument` checks that it loads and that a
  tap switches a variant.

## Related

- [Live tracks](live-tracks.md), [Stems](stems.md), [Controllers](controllers.md)
