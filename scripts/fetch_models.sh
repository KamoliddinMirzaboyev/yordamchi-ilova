#!/usr/bin/env bash
# Downloads the Uzbek ASR model (~34 MB) and Silero VAD (~2 MB) from the TinyASR
# repository, at the same commit as the vendored sources. Not committed to git.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
sha="$(cat "$root/native/third_party/tinyasr/COMMIT")"
dest="$root/app/assets/models"
mkdir -p "$dest"
for f in uz.tzf.gz silero_vad.onnx.gz; do
  if [ -s "$dest/$f" ]; then echo "have $f"; continue; fi
  echo "downloading $f"
  curl -fL --retry 3 -o "$dest/$f.part" \
    "https://raw.githubusercontent.com/dkaraush/tinyasr/$sha/models/$f"
  mv "$dest/$f.part" "$dest/$f"
done
ls -la "$dest"
