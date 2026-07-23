"""Log reading services - parses and filters backend log files for the admin logs viewer"""
import re
from pathlib import Path
from typing import Optional
from fastapi import HTTPException

LOGS_DIR = Path(__file__).parent.parent / "logs"
VALID_LOG_TYPES = {"app", "auth", "device", "error", "scheduler"}

LOG_LINE_PATTERN = re.compile(
    r"^(?P<timestamp>\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2},\d{3}) - "
    r"(?P<level>\w+) - (?P<name>[\w.]+) - (?P<message>.*)$"
)


def _parse_log_file(log_path: Path) -> list[dict]:
    """
    Read a log file and group lines into entries: any line matching the
    standard format starts a new entry; any line that doesn't (e.g. a
    traceback continuation line) is appended to the current entry's message.
    """
    if not log_path.exists():
        return []

    entries = []
    current = None

    with open(log_path, "r", encoding="utf-8", errors="replace") as f:
        for raw_line in f:
            line = raw_line.rstrip("\n")
            if not line:
                continue

            match = LOG_LINE_PATTERN.match(line)
            if match:
                if current:
                    entries.append(current)
                current = match.groupdict()
            else:
                if current:
                    current["message"] += "\n" + line
                else:
                    current = {"timestamp": None, "level": None, "name": None, "message": line}

        if current:
            entries.append(current)

    return entries


def read_log_entries(
    log_type: str,
    limit: int = 100,
    level: Optional[str] = None,
    search: Optional[str] = None,
) -> list[dict]:
    """Return the most recent `limit` log entries for a given log type, optionally filtered."""
    if log_type not in VALID_LOG_TYPES:
        raise HTTPException(status_code=404, detail=f"Unknown log type: {log_type}")

    log_path = LOGS_DIR / f"{log_type}.log"
    entries = _parse_log_file(log_path)

    if level:
        entries = [e for e in entries if e.get("level") == level.upper()]
    if search:
        entries = [e for e in entries if search.lower() in e["message"].lower()]

    entries.reverse()
    return entries[:limit]