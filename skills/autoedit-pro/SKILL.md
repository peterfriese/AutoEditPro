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
   Lock Agent-speaking PiP clips to the exact same center coordinates and
   keyframe `scale` at both ends (`0.24 ↔ 0.19` over `12` frames).
4. **Chapters, halos & perspective overlays**:
   - Put a consistent dark lower-third plate behind **every** chapter title,
     including Chapter 1.
   - If the NLE only supports 2D rotation, pre-warp perspective overlays (e.g.
     projecting a window onto a wall) with `ffmpeg` (`perspective` on `rgba` →
     ProRes 4444 `.mov`).
   - Keep outro iris + black hold tight (`~0.5–0.8s` after iris closes).

---

## 5. Export QC, 4K Thumbnails & Chapters

1. **Run `./scripts/qc_export.sh <exported.mp4>`**:
   - Target **`-14` to `-16 LUFS`** integrated (mic and system audio within
     `~1 LU`, True Peak `< -1.0 dBFS`).
   - Verify zero `1.5s+` silences in the body and spot-check key transition frames.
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
