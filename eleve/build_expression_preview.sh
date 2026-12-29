#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUTPUT_DIR="$ROOT_DIR/server/static/expression_preview"

cd "$SCRIPT_DIR"
flutter build web \
  -t lib/main_test_expression.dart --wasm \
  --base-href=/app/preview/expressions/

echo "Copying build to $OUTPUT_DIR..."
rm -rf "$OUTPUT_DIR"
mkdir -p "$OUTPUT_DIR"
cp -r build/web/. "$OUTPUT_DIR/"

# The expression demo does not use the music assets bundled by the full app.
if [[ -d "$OUTPUT_DIR/assets/assets/music" ]]; then
  rm -f "$OUTPUT_DIR/assets/assets/music/"*
fi

# Work around https://github.com/flutter/flutter/issues/53745.
if [[ -f "$OUTPUT_DIR/flutter_service_worker.js" ]]; then
  sed -i -e 's/return cache.addAll/cache.addAll/g' \
    "$OUTPUT_DIR/flutter_service_worker.js"
fi

echo "Done: /app/preview/expressions"
