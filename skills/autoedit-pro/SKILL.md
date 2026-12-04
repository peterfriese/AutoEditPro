---
name: autoedit-pro
description: >-
  Tool-agnostic AI video editing and YouTube publishing workflow. Turns long
  screen+webcam recordings (CleanShot Pro, Screen Studio, Camtasia, OBS) into
  polished, lip-synced 4K videos in your chosen NLE (Palmier Pro MCP, DaVinci
  Resolve, Premiere Pro, FCPXML) with semantic cuts, PiP/halo animations,
  LUFS loudness QC, 4K thumbnails, and chapter markers.
---

# AutoEdit Pro

A modular, cross-cutting workflow for turning raw screen + webcam recordings into
YouTube-ready 4K videos, thumbnails, and chapter metadata across different
recorders and NLEs.

---

## 1. Select Recorder & Editor Profiles

Before touching the timeline, load the matching profiles from `profiles/`:
- **Recorder profile** (`profiles/recorders/*.yaml`): defines bundle layout,
  webcam lip-sync offset metadata, and whether system/agent audio lives in a
  second audio stream (`0:a:1`) or separate file.
- **Editor profile** (`profiles/editors/*.yaml`): defines how timeline edits are
  executed (direct MCP tools vs. FCPXML/XMEML interchange), coordinate system
  conventions, and whether 3D perspective skew requires `ffmpeg` pre-rendering.

---

## 2. Ingestion & Lip-Sync Alignment

1. **Apply webcam sync offset from frame `0`**:
   - Example (`cleanshot-pro`): read `document.json` → `cameraTimeOffset` (often
     ~`-0.3189s` / `10` frames at `30 fps`) and slip every webcam clip (`V4`)
     by that exact offset relative to screen (`V1`).
   - Never leave `1`-frame gaps between webcam clips (causes a 1-frame flash).
2. **Preserve dual-track audio**:
   - If the screen recording contains both mic (`0:a:0`) and system/agent audio
     (`0:a:1`), extract `0:a:1` losslessly (`ffmpeg -i video.mov -map 0:a:1 -c:a copy system_audio.m4a`)
     onto `A2` and keep both `A1` and `A2` unmuted and volume-matched.
3. **Measure baseline speech loudness upfront**:
   - Measure active speech (`silenceremove` + `ebur128`) on `0:a:0` and `0:a:1` before placing clips (`ffmpeg -hide_banner -nostats -i video.mov -map 0:a:0 -af "silenceremove=stop_periods=-1:stop_duration=0.3:stop_threshold=-40dB,ebur128=peak=true" -f null -`) so initial track `volumeDb` gains hit `-14` to `-16 LUFS` with `< 1 LU` speaker spread on the first export.

---

## 3. Semantic Cutting & Boundary Hygiene

1. **Cut strictly on sentence boundaries** using word-level transcripts.
2. **Run a post-cut transcript audit** on the dialogue track:
   - Trim trailing orphan words caught at cut edges (e.g. `"For"`, `"To"`).
   - Trim false starts (e.g. `"find a— uh,"`) so every clip opens cleanly.
   - Confirm zero `1.5s+` dead-air silences in the body of the edit.
3. **Keep all tracks locked in sync**:
   When ripple-deleting, verify `V1`, `V4`, `A1`, `A2`, and overlay tracks stay
   aligned from `0` to `totalFrames` with zero gaps.

---

## 4. PiP Geometry, Transitions & Overlays

1. **Use one consistent PiP anchor** (e.g. `1:1` rounded square tucked into
   the bottom-left corner with uniform `3%`-height margins on left & bottom).
2. **Smooth full-screen → PiP transitions**:
   Animate `crop`, `position`, and `scale` over the exact same frame window (`18`
   frames) so the camera never jumps from 16:9 to 1:1 before shrinking.
3. **Zero-jump speaker scaling**:
   Lock Agent-speaking PiP clips to the exact same center coordinates and keyframe both `scale` (`0.24 ↔ 0.19` over `12` frames) and `position` (when the NLE anchors `position` to the uncropped top-left corner). Hold flat at `0.19` across consecutive Agent-speaking clips so the PiP doesn't bounce between cuts.
4. **Chapters, halos & perspective overlays**:
   - Put a consistent dark lower-third plate behind **every** chapter title, including Chapter 1 (place Chapter 1's plate **above** full-screen webcam so it's visible, and Chapters 2+ plates **below** webcam PiP so the PiP sits in front).
   - If the NLE only supports 2D rotation, pre-warp perspective overlays (e.g. projecting a window onto a wall) with `ffmpeg` (`perspective` on `rgba` → ProRes 4444 `.mov`). Scale the cropped source to canvas and zero out a `~6px` transparent (`alpha=0`) outer rim **before** `perspective=...:sense=destination` so edge-pixel clamping doesn't stretch dark border bands across the frame, then spot-check a single composite frame before importing.
   - Keep outro iris + black hold tight (`~0.5–0.8s` after iris closes, total trailing silence `< 1.5s`). If the NLE lacks animated ellipse-mask radius keyframes, pre-render a `42`-frame ProRes 4444 alpha iris-close `.mov` with `ffmpeg` `geq` (`24f` close + `18f` black hold).

---

## 5. Export QC, 4K Thumbnails & Chapters

1. **Run `./scripts/qc_export.sh <exported.mp4>`**:
   - Target **`-14` to `-16 LUFS`** integrated (mic and system audio within
     `~1 LU`, True Peak `< -1.0 dBFS`). Adjust `A1` and `A2` uniformly if the mix sits too quiet.
   - Verify zero `1.5s+` silences in the body and spot-check key transition frames.
   - If the NLE lacks a built-in limiter (`audio_limiter: false` in the editor profile) and `qc_export.sh` flags True Peak `>= -1.0 dBFS` or off-target LUFS, run a fast lossless-video `ffmpeg` `loudnorm` + limiter post-pass (`-c:v copy -c:a aac -b:a 256k -ar 48000 -af "loudnorm=I=-15:TP=-2.2:LRA=11,alimiter=limit=0.84:attack=2:release=50:level=disabled"`) instead of re-rendering 4K video, then re-run `./scripts/qc_export.sh`.
2. **4K YouTube thumbnails (`3840x2160`)**:
   - Extract a native 4K reference frame from the exported MP4.
   - Generate in a single pass (never chain edits-on-edits on the face).
   - Upscale with `lanczos` without `unsharp` (avoids orange-peel grain); use a
     `60/40` natural-to-smooth blend when needed.
   - Prefer developer-authentic framing (calm portrait, clean Title/Sentence Case
     typography, real visual proof) over clickbait hype.
3. **YouTube Chapters**:
   Derive exact `MM:SS` timestamps from the final timeline, starting the first
   chapter at `00:00`.
