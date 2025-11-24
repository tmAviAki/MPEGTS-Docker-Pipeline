path: scripts/run_teletext_pipeline.sh
# Project:MPEGTS-Docker-Pipeline Component:EntryPoint Version:v0.1.0
#!/bin/sh

# Core Teletext pipeline orchestrator.
# Stages:
#   1) ffprobe JSON → 01_ffprobe/ffprobe.json
#   2) Teletext PID detection → 01_ffprobe/teletext_pids.txt
#   3) tsanalyze + tspsi → 02_tsduck/
#   4) CCExtractor → 03_ccextractor/
#   5) Optional external Teletext extractor → 04_teletext_raw/
#   6) dvbsnoop TS / Teletext PID inspection → 05_dvbsnoop/
#   7) TTML validator hook → 06_validators/
#   8) WebVTT validator hook → 06_validators/
#   9) Optional diff harness → 07_diff/

set -u

print_usage() {
    cat <<EOF
Usage: run_teletext_pipeline.sh [OPTIONS] <input-ts>

Required:
  input-ts          Path to MPEG-TS file inside the container (e.g. /data/in.ts)

Options:
  --out-root DIR    Root output dir (default: /data/out)
  --teletext-pid N  Teletext PID in decimal (overrides automatic detection)
  --ref-vtt PATH    Reference WebVTT file for diff (optional)
  --ref-ttml PATH   Reference TTML file for diff (optional)
  --help            Show this help and exit

Environment:
  EXTRACT_DVB_TXT_CMD  Optional external Teletext extractor command.
                       Called with env: TS, OUT, PID.
EOF
}

OUT_ROOT="/data/out"
TELETEXT_PID=""
REF_VTT=""
REF_TTML=""
INPUT_TS=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --out-root)
            [ "$#" -ge 2 ] || { echo "Missing value for --out-root" >&2; exit 1; }
            OUT_ROOT=$2
            shift 2
            ;;
        --teletext-pid)
            [ "$#" -ge 2 ] || { echo "Missing value for --teletext-pid" >&2; exit 1; }
            TELETEXT_PID=$2
            shift 2
            ;;
        --ref-vtt)
            [ "$#" -ge 2 ] || { echo "Missing value for --ref-vtt" >&2; exit 1; }
            REF_VTT=$2
            shift 2
            ;;
        --ref-ttml)
            [ "$#" -ge 2 ] || { echo "Missing value for --ref-ttml" >&2; exit 1; }
            REF_TTML=$2
            shift 2
            ;;
        --help)
            print_usage
            exit 0
            ;;
        --*)
            echo "Unknown option: $1" >&2
            print_usage >&2
            exit 1
            ;;
        *)
            if [ -z "$INPUT_TS" ]; then
                INPUT_TS=$1
            else
                echo "Multiple input paths provided: $INPUT_TS and $1" >&2
                exit 1
            fi
            shift 1
            ;;
    esac
done

if [ -z "$INPUT_TS" ]; then
    echo "ERROR: input TS path is required." >&2
    print_usage >&2
    exit 1
fi

if [ ! -r "$INPUT_TS" ]; then
    echo "ERROR: input TS '$INPUT_TS' is not readable." >&2
    exit 1
fi

BASENAME=$(basename "$INPUT_TS")
JOB_NAME=${BASENAME%.*}
JOB_DIR="$OUT_ROOT/$JOB_NAME"

FFPROBE_DIR="$JOB_DIR/01_ffprobe"
TSDUCK_DIR="$JOB_DIR/02_tsduck"
CCEX_DIR="$JOB_DIR/03_ccextractor"
RAW_DIR="$JOB_DIR/04_teletext_raw"
DVBSNOOP_DIR="$JOB_DIR/05_dvbsnoop"
VALIDATORS_DIR="$JOB_DIR/06_validators"
DIFF_DIR="$JOB_DIR/07_diff"
LOG_DIR="$JOB_DIR/logs"

mkdir -p "$FFPROBE_DIR" "$TSDUCK_DIR" "$CCEX_DIR" "$RAW_DIR" \
    "$DVBSNOOP_DIR" "$VALIDATORS_DIR" "$DIFF_DIR" "$LOG_DIR"

SUMMARY="$JOB_DIR/job_summary.json"
PIPELINE_STATUS=0

log() {
    # Simple stderr log helper with stage prefix.
    # Usage: log "stage" "message"
    stage=$1
    shift
    printf '%s: %s\n' "$stage" "$*" >&2
}

write_summary_kv() {
    # Very small, line-oriented JSON-ish log; not strict JSON but easy to parse.
    # key=value pairs per line.
    key=$1
    value=$2
    printf '%s=%s\n' "$key" "$value" >> "$SUMMARY"
}

# Stage 1: ffprobe JSON
FFPROBE_JSON="$FFPROBE_DIR/ffprobe.json"
log "ffprobe" "Running ffprobe on $INPUT_TS"
if ffprobe -v error -hide_banner \
    -print_format json \
    -show_format -show_streams -show_programs \
    "$INPUT_TS" > "$FFPROBE_JSON" 2> "$LOG_DIR/ffprobe.stderr"
then
    log "ffprobe" "ffprobe JSON written to $FFPROBE_JSON"
    write_summary_kv "ffprobe.status" "ok"
else
    log "ffprobe" "ffprobe failed; see $LOG_DIR/ffprobe.stderr"
    write_summary_kv "ffprobe.status" "error"
    PIPELINE_STATUS=1
fi

# Stage 2: Teletext PID detection (only if not explicitly provided)
PID_LIST_FILE="$FFPROBE_DIR/teletext_pids.txt"
if [ -z "$TELETEXT_PID" ]; then
    if [ -s "$FFPROBE_JSON" ]; then
        log "detect-pid" "Detecting Teletext PIDs from ffprobe JSON"
        if python3 /opt/pipeline/scripts/detect_teletext_pids.py \
            "$FFPROBE_JSON" > "$PID_LIST_FILE" 2> "$LOG_DIR/detect_teletext_pids.stderr"
        then
            if [ -s "$PID_LIST_FILE" ]; then
                TELETEXT_PID=$(head -n 1 "$PID_LIST_FILE")
                log "detect-pid" "Detected Teletext PID: $TELETEXT_PID"
                write_summary_kv "teletext.pid.detected" "$TELETEXT_PID"
            else
                log "detect-pid" "No Teletext PIDs detected in ffprobe JSON."
                write_summary_kv "teletext.pid.detected" "none"
            fi
        else
            log "detect-pid" "PID detection failed; see detect_teletext_pids.stderr"
            write_summary_kv "teletext.pid.detected" "error"
        fi
    else
        log "detect-pid" "Skipping PID detection; ffprobe JSON is missing."
    fi
else
    log "detect-pid" "Using user-specified Teletext PID: $TELETEXT_PID"
    printf '%s\n' "$TELETEXT_PID" > "$PID_LIST_FILE"
    write_summary_kv "teletext.pid.override" "$TELETEXT_PID"
fi

# Stage 3: TSDuck (tsanalyze + tspsi)
# Usage: tsanalyze [options] [input-file] :contentReference[oaicite:6]{index=6}
#        tspsi [options] [input-file]      :contentReference[oaicite:7]{index=7}
if command -v tsanalyze >/dev/null 2>&1; then
    log "tsduck" "Running tsanalyze"
    if tsanalyze "$INPUT_TS" > "$TSDUCK_DIR/tsanalyze.txt" \
        2> "$LOG_DIR/tsanalyze.stderr"
    then
        write_summary_kv "tsanalyze.status" "ok"
    else
        log "tsduck" "tsanalyze failed; see tsanalyze.stderr"
        write_summary_kv "tsanalyze.status" "error"
        PIPELINE_STATUS=1
    fi
else
    log "tsduck" "tsanalyze not found in PATH; skipping TSDuck analysis."
    write_summary_kv "tsanalyze.status" "missing"
fi

if command -v tspsi >/dev/null 2>&1; then
    log "tsduck" "Running tspsi"
    if tspsi "$INPUT_TS" > "$TSDUCK_DIR/tspsi.txt" \
        2> "$LOG_DIR/tspsi.stderr"
    then
        write_summary_kv "tspsi.status" "ok"
    else
        log "tsduck" "tspsi failed; see tspsi.stderr"
        write_summary_kv "tspsi.status" "error"
        PIPELINE_STATUS=1
    fi
else
    log "tsduck" "tspsi not found in PATH; skipping PSI dump."
    write_summary_kv "tspsi.status" "missing"
fi

# Stage 4: CCExtractor Teletext extraction
# CCExtractor usage: "ccextractor the.sopranos.ts" (general help). :contentReference[oaicite:8]{index=8}
# Teletext-specific options such as -teletext, -tpage, -out, -utf8 are used in
# published examples, but exact behaviour for your version is UNVERIFIED and
# must be checked via "ccextractor --help". :contentReference[oaicite:9]{index=9}
if command -v ccextractor >/dev/null 2>&1; then
    log "ccextractor" "Running CCExtractor (TTXT output)"
    CCEX_TTXT="$CCEX_DIR/teletext.ttxt"
    if ccextractor "$INPUT_TS" \
        -out=ttxt \
        -utf8 \
        -o "$CCEX_TTXT" \
        > "$LOG_DIR/ccextractor.stdout" \
        2> "$LOG_DIR/ccextractor.stderr"
    then
        write_summary_kv "ccextractor.ttxt.status" "ok"
    else
        log "ccextractor" "CCExtractor TTXT stage failed (pipeline continues)."
        write_summary_kv "ccextractor.ttxt.status" "error"
    fi

    # Optional SRT output (UNVERIFIED options for your version).
    CCEX_SRT="$CCEX_DIR/teletext.srt"
    if ccextractor "$INPUT_TS" \
        -out=srt \
        -utf8 \
        -o "$CCEX_SRT" \
        >> "$LOG_DIR/ccextractor.stdout" \
        2>> "$LOG_DIR/ccextractor.stderr"
    then
        write_summary_kv "ccextractor.srt.status" "ok"
    else
        log "ccextractor" "CCExtractor SRT stage failed (pipeline continues)."
        write_summary_kv "ccextractor.srt.status" "error"
    fi
else
    log "ccextractor" "ccextractor not found; skipping Teletext extraction."
    write_summary_kv "ccextractor.status" "missing"
fi

# Stage 5: Optional external Teletext extractor
if [ "${EXTRACT_DVB_TXT_CMD-}" != "" ]; then
    if [ -n "${TELETEXT_PID:-}" ]; then
        log "extractor" "Running EXTRACT_DVB_TXT_CMD for PID $TELETEXT_PID"
        TS="$INPUT_TS" OUT="$RAW_DIR" PID="$TELETEXT_PID" \
            sh -c "$EXTRACT_DVB_TXT_CMD" \
            > "$LOG_DIR/extract_dvb_teletext.stdout" \
            2> "$LOG_DIR/extract_dvb_teletext.stderr" || \
            log "extractor" "External extractor exited non-zero (pipeline continues)."
        write_summary_kv "extractor.status" "invoked"
    else
        log "extractor" "EXTRACT_DVB_TXT_CMD set, but no Teletext PID known."
        write_summary_kv "extractor.status" "no-pid"
    fi
else
    write_summary_kv "extractor.status" "not-set"
fi

# Stage 6: dvbsnoop Teletext/TS inspection
# For offline TS files, dvbsnoop can read TS via -s ts -if <file>. :contentReference[oaicite:10]{index=10}
if command -v dvbsnoop >/dev/null 2>&1; then
    if [ -n "${TELETEXT_PID:-}" ]; then
        log "dvbsnoop" "Running dvbsnoop TS dump for PID $TELETEXT_PID"
        DVBSNOOP_OUT="$DVBSNOOP_DIR/dvbsnoop_ts_pid_${TELETEXT_PID}.txt"
        if dvbsnoop -s ts -if "$INPUT_TS" -n 200 "$TELETEXT_PID" \
            > "$DVBSNOOP_OUT" 2> "$LOG_DIR/dvbsnoop.stderr"
        then
            write_summary_kv "dvbsnoop.status" "ok"
        else
            log "dvbsnoop" "dvbsnoop failed; see dvbsnoop.stderr (pipeline continues)."
            write_summary_kv "dvbsnoop.status" "error"
        fi
    else
        log "dvbsnoop" "No Teletext PID known; skipping dvbsnoop."
        write_summary_kv "dvbsnoop.status" "no-pid"
    fi
else
    log "dvbsnoop" "dvbsnoop not found; skipping PES inspection."
    write_summary_kv "dvbsnoop.status" "missing"
fi

# Stage 7: TTML validator hook (placeholder)
# Intended future behaviour:
#   - If /opt/pipeline/validators/validate_ttml.sh exists and is executable,
#     invoke it on *.ttml files under 03_ccextractor/ or 04_teletext_raw/.
if command -v xmllint >/dev/null 2>&1 && \
   [ -x /opt/pipeline/validators/validate_ttml.sh ]; then
    log "ttml-validate" "Running TTML validator script."
    if /opt/pipeline/validators/validate_ttml.sh \
        "$JOB_DIR" > "$VALIDATORS_DIR/ttml_validator.log" 2>&1
    then
        write_summary_kv "validator.ttml.status" "ok"
    else
        log "ttml-validate" "TTML validator script failed."
        write_summary_kv "validator.ttml.status" "error"
    fi
else
    write_summary_kv "validator.ttml.status" "skipped"
fi

# Stage 8: WebVTT validator hook (placeholder)
# Intended future behaviour:
#   - If /opt/pipeline/validators/validate_webvtt.sh exists and is executable,
#     invoke it on *.vtt outputs; implementation will rely on webvtt-py. :contentReference[oaicite:11]{index=11}
if [ -x /opt/pipeline/validators/validate_webvtt.sh ]; then
    log "vtt-validate" "Running WebVTT validator script."
    if /opt/pipeline/validators/validate_webvtt.sh \
        "$JOB_DIR" > "$VALIDATORS_DIR/webvtt_validator.log" 2>&1
    then
        write_summary_kv "validator.vtt.status" "ok"
    else
        log "vtt-validate" "WebVTT validator script failed."
        write_summary_kv "validator.vtt.status" "error"
    fi
else
    write_summary_kv "validator.vtt.status" "skipped"
fi

# Stage 9: Optional diff harness
if [ -n "$REF_TTML" ] || [ -n "$REF_VTT" ]; then
    if [ -x /opt/pipeline/diff/diff_subtitles.sh ]; then
        log "diff" "Running subtitle diff harness."
        if /opt/pipeline/diff/diff_subtitles.sh \
            "$JOB_DIR" "$REF_TTML" "$REF_VTT" \
            > "$DIFF_DIR/diff.log" 2>&1
        then
            write_summary_kv "diff.status" "ok"
        else
            log "diff" "Diff harness failed."
            write_summary_kv "diff.status" "error"
        fi
    else
        log "diff" "Reference subtitles provided but diff_subtitles.sh missing."
        write_summary_kv "diff.status" "missing-script"
    fi
else
    write_summary_kv "diff.status" "not-requested"
fi

log "summary" "Job '$JOB_NAME' completed with status $PIPELINE_STATUS"
log "summary" "Artefacts available under: $JOB_DIR"
printf 'job.name=%s\n' "$JOB_NAME" >> "$SUMMARY"
printf 'job.dir=%s\n' "$JOB_DIR" >> "$SUMMARY"

exit "$PIPELINE_STATUS"

