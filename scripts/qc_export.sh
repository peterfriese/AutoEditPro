#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <exported-video.mp4>"
  exit 1
fi

VIDEO="$1"

echo "=== Metadata ==="
ffprobe -v error -show_entries format=duration,size,bit_rate \
  -show_entries stream=codec_name,width,height,r_frame_rate,sample_rate,channels \
  -of default=noprint_wrappers=1 "$VIDEO"

echo ""
echo "=== Loudness (ebur128) & Dead-Air Silences (>= 1.5s @ -38 dBFS) ==="
ffmpeg -hide_banner -nostats -i "$VIDEO" \
  -af "silencedetect=noise=-38dB:d=1.5,ebur128=peak=true" \
  -f null - 2>&1 | grep -E "silence_|Integrated loudness|I:|LRA:|True peak|Peak:" | tail -n 30
