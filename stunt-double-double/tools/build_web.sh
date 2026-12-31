#!/bin/sh
# Builds the browser version into build/site. Usage: GODOT=/path/to/godot tools/build_web.sh
set -e
cd "$(dirname "$0")/.."
mkdir -p build/web build/site
"${GODOT:-godot}" --headless --path . --export-release Web build/web/index.html
cp build/web/index.html build/web/index.js build/web/index.pck build/web/index.audio.worklet.js build/web/index.audio.position.worklet.js web/wasm_parts.js build/site/
gzip -9nc build/web/index.wasm > build/site/engine.bin
