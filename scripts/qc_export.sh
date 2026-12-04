#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <exported-video.mp4>"
  exit 1
fi

VIDEO="$1"
TMP_LOG=$(mktemp)
trap 'rm -f "$TMP_LOG"' EXIT

echo "=== Metadata ==="
ffprobe -v error -show_entries format=duration,size,bit_rate \
  -show_entries stream=codec_name,width,height,r_frame_rate,sample_rate,channels \
  -of default=noprint_wrappers=1 "$VIDEO"

ffmpeg -hide_banner -nostats -i "$VIDEO" \
  -af "silencedetect=noise=-38dB:d=1.5,ebur128=peak=true" \
  -f null - >"$TMP_LOG" 2>&1 || true

echo ""
echo "=== Dead-Air Silences (>= 1.5s @ -38 dBFS) ==="
SILENCE_LINES=$(grep -E "silence_start:|silence_end:" "$TMP_LOG" || true)
if [ -n "$SILENCE_LINES" ]; then
  echo "$SILENCE_LINES"
else
  echo "(none)"
fi
SILENCE_COUNT=$(printf '%s\n' "$SILENCE_LINES" | grep -c "silence_start:" || true)

echo ""
echo "=== Loudness Summary (ebur128) ==="
SUMMARY=$(awk '/Summary:/{found=1} found{print}' "$TMP_LOG")
echo "$SUMMARY"

LUFS=$(printf '%s\n' "$SUMMARY" | awk '/I:/{print $2; exit}')
TPK=$(printf '%s\n' "$SUMMARY" | awk '/Peak:/{print $2; exit}')

echo ""
echo "=== QC Checks ==="
python3 - "$LUFS" "$TPK" "$SILENCE_COUNT" <<'PY'
import sys

lufs_s, tpk_s, sil_s = sys.argv[1], sys.argv[2], sys.argv[3]
sil = int(sil_s or 0)
lufs = float(lufs_s) if lufs_s else None
tpk = float(tpk_s) if tpk_s else None

lufs_ok = lufs is not None and -16.5 <= lufs <= -13.5
tpk_ok = tpk is not None and tpk < -1.0
sil_ok = sil == 0

print(f"Integrated Loudness : {lufs_s} LUFS -> {'PASS' if lufs_ok else 'WARN'} (target -14..-16 LUFS)")
print(f"True Peak           : {tpk_s} dBFS -> {'PASS' if tpk_ok else 'WARN'} (target < -1.0 dBFS)")
print(f"Silences >= 1.5s    : {sil} -> {'PASS' if sil_ok else 'WARN'} (target 0 in body)")
PY
