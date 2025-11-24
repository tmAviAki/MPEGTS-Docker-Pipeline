path: diff/README.md
Project:MPEGTS-Docker-Pipeline Component:DiffHarness Version:v0.1.0
# Diff harness

This directory is reserved for subtitle diff tooling.

Expected future layout (not yet implemented):

- `diff_subtitles.sh`:
  - Invoked by `run_teletext_pipeline.sh` when present and executable.
  - Compares TTML/WebVTT outputs produced by the pipeline against
    reference TTML/WebVTT files passed via `--ref-ttml` and `--ref-vtt`.
  - Writes human-readable and machine-readable summaries under
    `07_diff/` in the job directory.

If `diff_subtitles.sh` is absent, the pipeline logs a `not-requested` or
`missing-script` status depending on whether reference files were
supplied.

