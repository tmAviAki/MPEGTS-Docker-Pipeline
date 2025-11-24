path: CHANGELOG.md
Project:MPEGTS-Docker-Pipeline Component:Changelog Version:v0.1.0
# Changelog

All notable changes to this project will be documented in this file.

## v0.1.0 - Core Dockerfile and pipeline scripts

- Added `Dockerfile` for the `mpegts-teletext-pipeline` image based on
  Ubuntu 24.04, installing ffmpeg/ffprobe, CCExtractor, dvbsnoop,
  tshark, Python 3 + `webvtt-py`, `xmllint`, and plumbing utilities.
- Added `scripts/run_teletext_pipeline.sh` as the main entrypoint,
  orchestrating:
  - ffprobe JSON inspection.
  - Teletext PID detection via `detect_teletext_pids.py`.
  - TSDuck (`tsanalyze`, `tspsi`) analysis (if installed).
  - CCExtractor Teletext extraction (TTXT and SRT).
  - Optional external Teletext extractor via `EXTRACT_DVB_TXT_CMD`.
  - dvbsnoop TS inspection for Teletext PID(s).
  - Placeholder TTML/WebVTT validators and diff harness hooks.
- Added `scripts/detect_teletext_pids.py` to identify Teletext subtitle
  PIDs (`codec_type="subtitle"`, `codec_name="dvb_teletext"`) from
  ffprobe JSON output. :contentReference[oaicite:32]{index=32}
- Introduced placeholder trees under `validators/` and `diff/` for future
  TTML/WebVTT validation and diff harness implementations.
- Updated `README.md` and `SETUP.md` to document the container, build
  arguments, and pipeline behaviour.
- Updated `Makefile` version to `v0.1.0`.

## v0.0.1 - Initial scaffold

- Created initial repository structure for `MPEGTS-Docker-Pipeline`.
- Added `.gitignore` for common Python, editor, and project artefacts.
- Added `README.md` with high-level project description.
- Added `SETUP.md` with initial setup and release notes for the scaffold.
- Added `CHANGELOG.md` and `RELEASE_NOTES.md` for release tracking.
- Added `Makefile` with build, run, clean, dist, and release targets.
- Added `scripts/bootstrap_repo.sh` for Git and remote initialisation.

