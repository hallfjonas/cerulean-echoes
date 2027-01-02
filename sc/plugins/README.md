# Plugins

`Ce808`: the 808 bass drum of the drum machine (`src/Ce808.cpp`, used through `sc/lib/kick808ring.scd`).

`CeJPverb`: the reverb JPverb by Julian Parker (`src/JPverbRaw.cpp`, `src/jpverb/`, from
[sc3-plugins](https://github.com/supercollider/sc3-plugins) d79bd21, unchanged, GPL 2 or later: `src/jpverb/LICENSE-GPL2.txt`), used
through `sc/lib/reverbjp.scd`. Chosen by ear on 2027-01-02 against the convolution and NHHall.

Nothing has to be installed: `path.scd` adds this folder to the places where SuperCollider's server looks for plugins
(`SC_PLUGIN_PATH`). The `.scx` files are for macOS (Apple Silicon and Intel), the `.so` files for Linux. They are built by `build.sh`; run it
again after a change to `src/` and commit the results. Without the plugin the drum machine plays its older 808 kick
(`sc/sounds/kick808.scd`) and its reverb is the convolution (`ce_reverb`, `sc/lib/mixer.scd`).
