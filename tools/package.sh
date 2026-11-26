#!/bin/sh
# Builds the archive for the OpenAI plugin portal: plugin files only.
set -eu
cd "$(dirname "$0")/.."
# Stops if a public text uses a term from tools/banned-terms.local (one pattern per line, kept out of Git).
if [ -f tools/banned-terms.local ]; then
  if grep -rniE -f tools/banned-terms.local skills README.md .claude-plugin/plugin.json .claude-plugin/marketplace.json; then
    echo "Banned term found. Remove it, then package again." >&2
    exit 1
  fi
else
  echo "Note: tools/banned-terms.local not found, so the term check did not run." >&2
fi
version=$(python3 -c "import json; print(json.load(open('.claude-plugin/plugin.json'))['version'])")
mkdir -p dist
out="dist/meshlite-plugin-$version.zip"
rm -f "$out"
zip -qr "$out" .claude-plugin/plugin.json .claude-plugin/icon.png skills README.md LICENSE -x '*.DS_Store'
echo "$out"
