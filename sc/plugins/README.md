# Plugins

`Ce808`: the 808 bass drum of the drum machine (`src/Ce808.cpp`, used through `sc/lib/kick808ring.scd`).

`CeSvf`: low-pass and high-pass of the drum bus (`src/CeSvf.cpp`, used through `sc/lib/drumbus.scd`): state-variable filters after
Andrew Simper and Vadim Zavalishin. Standing still they sound as the biquads before; moved fast they do not jump (a 60 Hz tone of
0.5 rose to 1.92 with the biquads, to 0.77 now).

`CeJPverb`: the reverb JPverb by Julian Parker (`src/JPverbRaw.cpp`, `src/jpverb/`, from
[sc3-plugins](https://github.com/supercollider/sc3-plugins) d79bd21, unchanged, GPL 2 or later: `src/jpverb/LICENSE-GPL2.txt`), used
through `sc/lib/reverbjp.scd`. Chosen by ear on 2027-01-02 against the convolution and NHHall.

Nothing has to be installed: `path.scd` adds this folder to the places where SuperCollider's server looks for plugins
(`SC_PLUGIN_PATH`). The `.scx` files are for macOS (Apple Silicon and Intel), the `.so` files for Linux. They are built by `build.sh`; run it
again after a change to `src/` and commit the results. Without the plugin the drum machine plays its older 808 kick
(`sc/sounds/kick808.scd`) the two biquads, and its reverb is the convolution (`ce_reverb`, `sc/lib/mixer.scd`).
