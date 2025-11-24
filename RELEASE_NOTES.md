path: RELEASE_NOTES.md
Project:MPEGTS-Docker-Pipeline Component:ReleaseNotes Version:v0.1.0
# Release notes

## v0.1.0

Release type: feature (backwards-compatible).

This release provides:

- A `Dockerfile` for the `mpegts-teletext-pipeline` image, using Ubuntu
  24.04 as a base and installing:
  - ffmpeg/ffprobe.
  - ccextractor (UNVERIFIED availability for this base).
  - dvbsnoop (UNVERIFIED availability for this base).
  - tshark.
  - python3, python3-pip, and `webvtt-py`.
  - libxml2-utils (xmllint), ca-certificates, wget, jq.
  - Optional TSDuck via a `.deb` URL supplied at build time through the
    `TSDUCK_DEB_URL` build-arg. :contentReference[oaicite:33]{index=33}
- The core pipeline entrypoint:
  - `scripts/run_teletext_pipeline.sh` (orchestrator).
- Teletext PID detection helper:
  - `scripts/detect_teletext_pids.py`.
- Placeholder trees for:
  - `validators/` (future TTML/WebVTT validators).
  - `diff/` (future subtitle diff harness).
- Updated documentation:
  - `README.md` now describes the container and pipeline stages.
  - `SETUP.md` documents Docker build and run flows.
- Updated `CHANGELOG.md` and `Makefile` for version `v0.1.0`.

## v0.0.1

Release type: initial scaffold.

This release provided:

- Repository bootstrap for `MPEGTS-Docker-Pipeline`.
- Basic project documentation:
  - `.gitignore`
  - `README.md`
  - `SETUP.md`
  - `CHANGELOG.md`
  - `RELEASE_NOTES.md`
- A `Makefile` with:
  - `build`, `run`, `clean`, `dist` targets.
  - `release-patch`, `release-minor`, `release-major` targets that:
    - Compute a new semantic version from the current `VERSION`.
    - Build a distribution tarball in `dist/`.
    - Generate a SHA-256 checksum.
    - Create and push a Git tag plus the `main` branch to `origin`.
- A `scripts/bootstrap_repo.sh` helper to initialise the Git repository
  and configure the `origin` remote.

