#!/bin/sh
# Builds the plugins in src/ for macOS (Apple Silicon and Intel in one file) and Linux (x86_64), on any computer.
# Needs zig 0.13 (`pip install ziglang==0.13.0`) as the compiler, and the headers of SuperCollider's source:
#   git clone --depth 1 -b Version-3.14.1 https://github.com/supercollider/supercollider.git
#   SC_SRC=…/supercollider sc/plugins/build.sh
set -eu
: "${SC_SRC:?set SC_SRC to the SuperCollider source folder}"
cd "$(dirname "$0")"
tmp=$(mktemp -d)
for src in src/*.cpp; do
	name=$(basename "$src" .cpp)
	[ "$name" = JPverbRaw ] && name=CeJPverb   # a name of its own, so an installed sc3-plugins does not clash
	cxx() { python3 -m ziglang c++ -std=c++17 -O3 -shared -fvisibility=hidden -I"$SC_SRC/include/common" -I"$SC_SRC/include/plugin_interface" -Isrc/jpverb -DSC_FAUST_PREFIX='"Ce"' "$src" "$@"; }
	cxx -target x86_64-linux-gnu.2.28 -fPIC -s -o "$name.so"
	cxx -target aarch64-macos.11.0 -o "$tmp/arm64"
	cxx -target x86_64-macos.11.0 -o "$tmp/x86_64"
	python3 fat.py "$name.scx" "$tmp/arm64" "$tmp/x86_64"
done
rm -f "$tmp"/*; rmdir "$tmp"
