# AutoEdit Pro

**Tool-agnostic AI video editing & YouTube publishing workflow.**

AutoEdit Pro turns long-form screen + webcam recordings (e.g. a 55-minute CleanShot Pro, Screen Studio, or Camtasia capture) into a tight, lip-synced, loudness-matched 4K YouTube video—complete with animated PiP, speaker halos, chapter plates, perspective overlays, 4K thumbnails, and frame-accurate `00:00` chapter markers.

---

## Architecture

AutoEdit Pro decouples the **editing pipeline** from any single recorder or NLE by using pluggable YAML profiles:

```text
[ Recorder Profile ] ──► [ Ingestion & Sync ] ──► [ Semantic Cut & QC ] ──► [ Editor Profile ] ──► [ 4K Export & Thumbnails ]
  CleanShot Pro            cameraTimeOffset         Sentence boundaries      Palmier Pro (MCP)      ebur128 (-14..-16 LUFS)
  Screen Studio            Dual-audio extraction    Orphan-word audit        DaVinci Resolve        Single-pass 4K thumbnails
  Camtasia / OBS           Track normalization      Silence check (<1.5s)    Premiere / FCPXML      00:00 YouTube chapters
```

---

## Repository Structure

```text
AutoEditPro/
├── README.md
├── docs/
│   └── architecture.md              # Pipeline stages, coordinate math, and QC standards
├── profiles/
│   ├── recorders/
│   │   ├── cleanshot-pro.yaml       # .cleanshotvideo bundle & cameraTimeOffset rules
│   │   ├── screen-studio.yaml       # Screen Studio bundle profile
│   │   └── camtasia.yaml            # Camtasia / generic dual-stream profile
│   └── editors/
│       ├── palmier-pro.yaml         # Palmier Pro MCP editor profile
│       ├── davinci-resolve.yaml     # DaVinci Resolve MCP / FCPXML profile
│       └── premiere-pro.yaml        # Premiere Pro XMEML profile
├── schemas/
│   └── profile.schema.json          # JSON Schema for recorder & editor profiles
├── scripts/
│   └── qc_export.sh                 # Post-export ffmpeg LUFS + silence QC check
└── skills/
    └── autoedit-pro/
        └── SKILL.md                 # Cross-cutting Antigravity skill
```

---

## Quick Start

1. Open this repository in **Antigravity** (the `skills/autoedit-pro/SKILL.md` skill is discovered automatically).
2. Point the agent at your raw recording bundle and choose your recorder & editor profiles:
   > *"Use `autoedit-pro` with the `cleanshot-pro` recorder profile and `palmier-pro` editor profile to turn this recording into a tight 10–15 minute 4K YouTube video with lip-synced PiP, pulsing halos, chapter plates, and 4K thumbnails."*
3. Run `./scripts/qc_export.sh <exported.mp4>` before uploading to verify `-14` to `-16 LUFS` loudness and zero `1.5s+` dead-air gaps.
