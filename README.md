path: README.md
Project:MPEGTS-Docker-Pipeline Component:Readme Version:v0.1.0
# MPEGTS-Docker-Pipeline

Offline, containerised analysis pipeline for MPEG-TS files carrying DVB
Teletext subtitles.

The `mpegts-teletext-pipeline` Docker image is intended to be run as:

- `docker build -t mpegts-teletext-pipeline .`
- `docker run --rm -v /host/path:/data mpegts-teletext-pipeline /data/input.ts`

Where:

- `/data/input.ts` is an MPEG-TS file with DVB Teletext subtitles.
- `/data/out/<basename>/` inside the container will contain all artefacts
  for that input, organised per pipeline stage.

## Pipeline overview

The high-level fixed pipeline is:

1. `ffprobe` JSON inspection of the input TS using `-print_format json`,
   `-show_format`, `-show_streams`, and `-show_programs`. :contentReference[oaicite:14]{index=14}
2. Teletext PID detection using the ffprobe JSON:
   - Locate streams where `codec_type == "subtitle"` and
     `codec_name == "dvb_teletext"`. :contentReference[oaicite:15]{index=15}
   - Extract PIDs from the `id` field.
3. TSDuck analysis:
   - `tsanalyze` for TS-level statistics. :contentReference[oaicite:16]{index=16}
   - `tspsi` for PSI/SI decoding and Teletext descriptor inspection. :contentReference[oaicite:17]{index=17}
4. CCExtractor for Teletext subtitle extraction (TTXT and SRT).
   - General usage follows the documented pattern
     `ccextractor <input.ts> -out=ttxt -utf8 -o <output.ttxt>`.
     Exact behaviour and additional flags for your build must be verified
     via `ccextractor --help`. :contentReference[oaicite:18]{index=18}
   - Teletext→WebVTT support in CCExtractor is currently **UNVERIFIED**.
5. Optional Teletext PES / data-unit extraction via an external command
   (`EXTRACT_DVB_TXT_CMD`) that is not defined by this project and must be
   provided by the caller.
6. dvbsnoop for Teletext PID inspection on the detected Teletext PID(s),
   using TS-from-file mode (`-s ts -if <file>`). :contentReference[oaicite:19]{index=19}
7. TTML and WebVTT validation:
   - TTML via `xmllint` and a TTML/EBU-TT-D XSD (exact schema path
     UNVERIFIED and to be supplied later). :contentReference[oaicite:20]{index=20}
   - WebVTT via the `webvtt-py` Python library. :contentReference[oaicite:21]{index=21}
8. Optional TTML/WebVTT diff harness against reference subtitle files if
   provided.

All artefacts are written under:

- `/data/out/<input-basename>/` with subdirectories:
  - `01_ffprobe/`
  - `02_tsduck/`
  - `03_ccextractor/`
  - `04_teletext_raw/`
  - `05_dvbsnoop/`
  - `06_validators/`
  - `07_diff/`
  - `logs/`

The container runs as a non-root user and relies on the host to mount a
writable `/data` directory.

## Docker image

The provided `Dockerfile` currently uses `ubuntu:24.04` as a base and
installs:

- `ffmpeg` (for `ffprobe`).
- `ccextractor` (UNVERIFIED package availability for this base).
- `dvbsnoop` (UNVERIFIED package availability for this base).
- `tshark`.
- `python3`, `python3-pip`.
- `libxml2-utils` (for `xmllint`).
- `ca-certificates`, `wget`, `jq`.
- `webvtt-py` via `pip`.

TSDuck is installed via a `.deb` whose URL must be supplied at build time
through the `TSDUCK_DEB_URL` build argument. The exact URL and version are
**not** hard-coded in this repository and must be taken from the official
TSDuck downloads or GitHub releases. :contentReference[oaicite:22]{index=22}

## Entrypoint

The container entrypoint is the `run_teletext_pipeline.sh` script under
`/opt/pipeline/scripts`, invoked via `sh`:

- Default: `docker run --rm -v /host/path:/data mpegts-teletext-pipeline --help`
- Typical run:

  ```sh
  docker run --rm -v /host/path:/data \
    mpegts-teletext-pipeline /data/input.ts

