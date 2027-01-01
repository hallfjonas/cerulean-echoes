# Own UGens

`Ce808`: the 808 bass drum of the drum machine (`src/Ce808.cpp`, used through `sc/lib/kick808ring.scd`).

Nothing has to be installed: `path.scd` adds this folder to the places where SuperCollider's server looks for plugins
(`SC_PLUGIN_PATH`). `Ce808.scx` is for macOS (Apple Silicon and Intel), `Ce808.so` for Linux. They are built by `build.sh`; run it
again after a change to `src/` and commit the results. Without the plugin the drum machine plays its older 808 kick
(`sc/sounds/kick808.scd`).
