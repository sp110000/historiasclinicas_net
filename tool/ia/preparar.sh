#!/usr/bin/env bash
set -euo pipefail
destino="$1/ia-motor"
cd "$(dirname "$0")"
npm ci --ignore-scripts --no-audit --no-fund
base=node_modules/@wllama
mkdir -p "$destino"
cp "$base/wllama/esm/index.js" "$destino/index.js"
cp "$base/wllama/esm/wasm/wllama.wasm" "$destino/motor.wasm"
cp "$base/wllama-compat/wasm/wllama.wasm" "$destino/compat.wasm"
for pkg in wllama wllama-compat; do
  find "$base/$pkg" -maxdepth 1 -iname 'license*' -type f -exec cp '{}' "$destino/LICENSE-$pkg.txt" \;
done
