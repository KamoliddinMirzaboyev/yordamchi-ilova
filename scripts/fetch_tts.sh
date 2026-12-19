#!/usr/bin/env bash
# Builds app/assets/tts/ for the Piper Uzbek voice (uz_UZ-cv30fd02-medium, CC0).
#  - the voice comes from rhasspy/piper-voices (Hugging Face), checked by SHA-256;
#  - sherpa-onnx needs a few metadata entries inside the .onnx (added with the `onnx` package);
#  - espeak-ng-data must be new enough to know Uzbek: it is taken from the `piper-tts` wheel (>= 1.9).
# Needs: python3 (venv), curl, gzip. Output is not committed (see .gitignore).
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=app/assets/tts
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
BASE=https://huggingface.co/rhasspy/piper-voices/resolve/main/uz/uz_UZ/cv30fd02/medium
SHA=17f58be9ccfdb33330a7cee6ebb4729458779f62fe030f8d1147f6135ba65e27

mkdir -p "$OUT"
curl -fsSL -o "$WORK/uz.onnx" "$BASE/uz_UZ-cv30fd02-medium.onnx"
curl -fsSL -o "$WORK/uz.json" "$BASE/uz_UZ-cv30fd02-medium.onnx.json"
echo "$SHA  $WORK/uz.onnx" | sha256sum -c -

python3 -m venv "$WORK/venv"
VBIN="$WORK/venv/bin"; [ -d "$WORK/venv/Scripts" ] && VBIN="$WORK/venv/Scripts" # Windows (Git Bash)
"$VBIN/python" -m pip -q install onnx piper-tts
"$VBIN/python" - "$WORK" "$OUT" <<'PY'
import json, os, sys, zipfile, shutil, onnx, piper_tts
work, out = sys.argv[1], sys.argv[2]
cfg = json.load(open(f"{work}/uz.json"))
with open(f"{out}/tokens.txt", "w", encoding="utf-8") as f:
    for s, i in cfg["phoneme_id_map"].items():
        if s == "\n" or len(s) > 1:
            continue
        f.write(f"{s} {i[0] if isinstance(i, list) else i}\n")
m = onnx.load(f"{work}/uz.onnx")
while len(m.metadata_props):
    m.metadata_props.pop()
meta = {"model_type": "vits", "comment": "piper", "language": "Uzbek",
        "voice": cfg["espeak"]["voice"], "version": 1, "has_espeak": 1, "has_g2pw": 0,
        "n_speakers": cfg["num_speakers"], "sample_rate": cfg["audio"]["sample_rate"]}
for k, v in meta.items():
    p = m.metadata_props.add(); p.key = k; p.value = str(v)
onnx.save(m, f"{work}/uz_meta.onnx")
src = os.path.join(os.path.dirname(piper_tts.__file__), "espeak-ng-data")
keep = {"uz_dict", "ky_dict", "en_dict", "ru_dict"}
with zipfile.ZipFile(f"{out}/espeak-ng-data.zip", "w", zipfile.ZIP_DEFLATED, 9) as z:
    for d, _, files in os.walk(src):
        for f in files:
            if f.endswith("_dict") and f not in keep:
                continue
            p = os.path.join(d, f)
            z.write(p, os.path.relpath(p, src))
PY
gzip -9 -c "$WORK/uz_meta.onnx" > "$OUT/uz.onnx.gz"
echo "done: $(ls -1 $OUT | tr '\n' ' ')"
