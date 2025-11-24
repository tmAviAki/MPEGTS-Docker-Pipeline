path: SETUP.md
Project:MPEGTS-Docker-Pipeline Component:Setup Version:v0.1.0
# Setup guide (v0.1.0)

This document describes the high-level setup for the
`MPEGTS-Docker-Pipeline` project.

At this stage, TTML/WebVTT validators and diff harnesses are placeholders;
the core container and pipeline orchestrator are implemented.

## 1. Prerequisites (conceptual)

The final Docker image is expected to rely on the following tools inside
the container:

- `ffprobe` (part of FFmpeg) for MPEG-TS inspection. :contentReference[oaicite:23]{index=23}
- TSDuck (`tsanalyze`, `tspsi`) for TS and PSI/SI analysis. :contentReference[oaicite:24]{index=24}
- CCExtractor for DVB Teletext subtitle extraction to TTXT/SRT. :contentReference[oaicite:25]{index=25}
- `dvbsnoop` for Teletext/TS inspection using TS-from-file mode. :contentReference[oaicite:26]{index=26}
- `xmllint` for TTML validation against a TTML/EBU-TT-D XSD. :contentReference[oaicite:27]{index=27}
- Python 3 with `webvtt-py` for WebVTT parsing/validation. :contentReference[oaicite:28]{index=28}

The exact installation method and package presence for:

- TSDuck (via `.deb`).
- CCExtractor.
- dvbsnoop.

are currently **UNVERIFIED** for any specific Ubuntu/Debian release and
must be validated against the chosen base image (for example,
`ubuntu:24.04`).

No assumptions should be made about direct Teletext-to-WebVTT support in
CCExtractor; that capability is **UNVERIFIED** until confirmed by
on-device tests.

## 2. Cloning and bootstrapping the repository

From an empty working directory:

```sh
git clone git@github.com:tmAviAki/MPEGTS-Docker-Pipeline.git
cd MPEGTS-Docker-Pipeline

