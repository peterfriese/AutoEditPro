# AutoEdit Pro Architecture

## 1. Pipeline Stages

1. **Profile Resolution**: Match the input recording bundle to a `profiles/recorders/*.yaml` profile and the target NLE to a `profiles/editors/*.yaml` profile.
2. **Ingestion & Sync**: Read recorder metadata (`cameraTimeOffset`, frame rate, dual audio streams), extract secondary system/agent audio if embedded, and lock webcam lip-sync from frame `0`.
3. **Semantic Rough Cut**: Transcribe dialogue and cut strictly on sentence boundaries, preserving complete thoughts and alternating speaker turns.
4. **Visual Polish**:
   - Consistent `1:1` rounded-square PiP with uniform corner margins (`3%` canvas height on left & bottom).
   - Keyframed `crop` + `position` + `scale` on full-screen ↔ PiP transitions.
   - Speaker-aware PiP scaling + pulsing accent halo.
   - Option E dark lower-third plates behind every chapter title (including Chapter 1).
   - Pre-warped ProRes 4444 `.mov` overlays when the editor lacks native 3D corner-pinning.
5. **Post-Cut & Post-Export QC**:
   - Audit clip edges against raw transcripts for orphan words or false starts.
   - Run `./scripts/qc_export.sh` to verify `-14` to `-16 LUFS` loudness and zero `1.5s+` dead-air gaps.
6. **4K Thumbnails & Chapters**:
   - Extract a native 4K portrait frame, generate a single-pass developer-authentic thumbnail, upscale cleanly with `lanczos` (no `unsharp`), and output `00:00`-anchored YouTube chapters.
