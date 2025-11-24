path: validators/README.md
Project:MPEGTS-Docker-Pipeline Component:Validators Version:v0.1.0
# Validators

This directory is reserved for TTML and WebVTT validators.

Expected future layout (not yet implemented):

- `validate_ttml.sh`:
  - Invoked by `run_teletext_pipeline.sh` when present and executable.
  - Uses `xmllint` and a TTML/EBU-TT-D XSD to validate TTML outputs. :contentReference[oaicite:34]{index=34}
- `validate_webvtt.sh`:
  - Invoked by `run_teletext_pipeline.sh` when present and executable.
  - Uses the `webvtt-py` Python package to parse and validate WebVTT
    files. :contentReference[oaicite:35]{index=35}

Both scripts are optional; the pipeline will log a `skipped` status if
they are absent.

