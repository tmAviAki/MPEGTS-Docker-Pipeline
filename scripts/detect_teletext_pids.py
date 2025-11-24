path: scripts/detect_teletext_pids.py
# Project:MPEGTS-Docker-Pipeline Component:DetectTeletextPids Version:v0.1.0
#!/usr/bin/env python3
"""
Detect Teletext subtitle PIDs from an ffprobe JSON report.

Heuristic:
  - Iterate over streams[].
  - Select streams where:
      codec_type == "subtitle"
      codec_name == "dvb_teletext"
    (ffprobe reports Subtitle: dvb_teletext for DVB Teletext subtitles). :contentReference[oaicite:12]{index=12}
  - Extract the PID from the "id" field if present. Common patterns:
      - "0x17e2" (hex string)
      - "123"    (decimal string)
      - 330      (integer)
  - Print one PID per line (decimal).

If no Teletext PIDs are found, nothing is printed and the script exits with 0.

Any JSON parsing errors are reported to stderr and exit code 1.
"""

import json
import sys
from typing import Any, Iterable, List


def _to_int_pid(stream_id: Any) -> int:
    """
    Best-effort conversion of ffprobe stream 'id' into a decimal PID.

    Returns:
        int PID

    Raises:
        ValueError if conversion is not possible.
    """
    if isinstance(stream_id, int):
        if stream_id < 0:
            raise ValueError("Negative PID not allowed")
        return stream_id

    if isinstance(stream_id, str):
        s = stream_id.strip()
        # ffprobe often reports TS PID as hex ("0x17e2") in text output.
        if s.lower().startswith("0x"):
            return int(s, 16)
        return int(s, 10)

    raise ValueError(f"Unsupported id type: {type(stream_id)!r}")


def detect_pids(report: dict) -> List[int]:
    """Return a list of Teletext PIDs (decimal) from the ffprobe JSON."""
    pids: List[int] = []
    streams: Iterable[dict] = report.get("streams", []) or []

    for stream in streams:
        if not isinstance(stream, dict):
            continue
        ctype = stream.get("codec_type") or ""
        cname = stream.get("codec_name") or ""
        if ctype != "subtitle":
            continue
        # Teletext subtitles show as "dvb_teletext". :contentReference[oaicite:13]{index=13}
        if cname != "dvb_teletext":
            continue

        sid = stream.get("id")
        if sid is None:
            # Some ffprobe builds may not expose a PID-like id; skip.
            continue

        try:
            pid = _to_int_pid(sid)
        except ValueError:
            continue

        if pid not in pids:
            pids.append(pid)

    return pids


def main(argv: List[str]) -> int:
    if len(argv) != 2:
        sys.stderr.write(
            "Usage: detect_teletext_pids.py <ffprobe-json-file>\n"
        )
        return 1

    json_path = argv[1]
    try:
        with open(json_path, "r", encoding="utf-8") as f:
            report = json.load(f)
    except OSError as exc:
        sys.stderr.write(f"ERROR: cannot read JSON file: {exc}\n")
        return 1
    except json.JSONDecodeError as exc:
        sys.stderr.write(f"ERROR: invalid JSON: {exc}\n")
        return 1

    pids = detect_pids(report)
    for pid in pids:
        print(pid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))

