path: Dockerfile
# Project:MPEGTS-Docker-Pipeline Component:Dockerfile Version:v0.1.0
FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ARG TSDUCK_DEB_URL=""

# Base tools and media/analysis packages.
# - ffmpeg provides ffprobe (JSON output documented via -print_format json,
#   -show_format, -show_streams, -show_programs). :contentReference[oaicite:0]{index=0}
# - libxml2-utils provides xmllint. :contentReference[oaicite:1]{index=1}
# - tshark is the console Wireshark; installed via apt on Ubuntu. :contentReference[oaicite:2]{index=2}
# - ccextractor and dvbsnoop package names are correct for Debian/Ubuntu,
#   but availability on Ubuntu 24.04 is UNVERIFIED and must be tested. :contentReference[oaicite:3]{index=3}
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ffmpeg \
        ccextractor \
        dvbsnoop \
        tshark \
        python3 \
        python3-pip \
        libxml2-utils \
        ca-certificates \
        wget \
        jq \
    && rm -rf /var/lib/apt/lists/*

# Optional: install TSDuck from an official .deb.
# Pattern (UNVERIFIED URL; you must supply a real one from the official
# TSDuck downloads or GitHub releases): :contentReference[oaicite:4]{index=4}
#   wget https://github.com/tsduck/tsduck/releases/download/vX.Y.Z/tsduck_...debian12_amd64.deb
#   dpkg -i tsduck_...debian12_amd64.deb
#   apt-get -f install
#
# Here we just implement the mechanism; the actual URL MUST be provided
# via --build-arg TSDUCK_DEB_URL=... at build time.
RUN if [ -n "$TSDUCK_DEB_URL" ]; then \
      echo "Installing TSDuck from TSDUCK_DEB_URL (UNVERIFIED):" >&2; \
      echo "  $TSDUCK_DEB_URL" >&2; \
      wget -O /tmp/tsduck.deb "$TSDUCK_DEB_URL" && \
      dpkg -i /tmp/tsduck.deb || \
      (apt-get update && apt-get install -y -f && rm -rf /var/lib/apt/lists/*); \
    else \
      echo "TSDUCK_DEB_URL not set; skipping TSDuck install." >&2; \
    fi

# webvtt-py via pip (for WebVTT validation later). :contentReference[oaicite:5]{index=5}
RUN python3 -m pip install --no-cache-dir webvtt-py

# Pipeline directories.
RUN mkdir -p /opt/pipeline/scripts \
           /opt/pipeline/validators \
           /opt/pipeline/diff \
           /data/out

# Copy pipeline scripts and placeholder trees.
COPY scripts/ /opt/pipeline/scripts/
# At this stage, validators/ and diff/ may only contain placeholder docs.
COPY validators/ /opt/pipeline/validators/
COPY diff/ /opt/pipeline/diff/

# Ensure main scripts are executable (others can be added later).
RUN chmod +x /opt/pipeline/scripts/run_teletext_pipeline.sh \
              /opt/pipeline/scripts/detect_teletext_pids.py || true

# Non-root runtime user.
RUN useradd -m -d /home/ttx -s /usr/sbin/nologin ttx && \
    chown -R ttx:ttx /opt/pipeline /data

USER ttx
WORKDIR /opt/pipeline

# Entrypoint runs the pipeline script via /bin/sh so our header line
# remains a comment and does not break execution.
ENTRYPOINT ["sh", "/opt/pipeline/scripts/run_teletext_pipeline.sh"]
CMD ["--help"]

