"""Extract marker -> value pairs from a scenario server log.

Two marker families are used by the scenarios and both have to work, otherwise
half of the evidence in `tests/logs/` cannot be re-derived:

`COUNT_<LABEL>_<NAME>` (scenario4/5/6) - a scoreboard count, printed either
before or after the value:

    System chat: total has 49 [cnt]
    [Not Secure] [Server] COUNT_MOD_WITHER_CAGE_BRICKS_BEFORE

or (scenario5.sh §A/§E):

    [Not Secure] [Server] COUNT_MOD_ITEM_ENTITIES
    System chat: total has 5 [cnt]

`MARK_<NAME>` (scenario7 and the 1.0.4 lava/burn fixtures) - a marker that is
printed only when a condition holds (`execute if block ... run say MARK_...`).
Such a marker usually has no number at all: its presence *is* the result. When a
`total has N [cnt]` sits next to it, the number is reported instead.

Each marker is paired with the nearest unused `total has N [cnt]` within
MAX_GAP lines, in either direction. Do not assume a single order: the old
version of this script assumed "total has" always precedes the marker and
reported 0 instead of 5 for COUNT_MOD_ITEM_ENTITIES, and copied the previous
marker's value for SILVERFISH_ENTITIES_*.

Usage:
    python3 tools/parse_markers.py <server.log> MOD|VANILLA|ALL
"""

import re
import sys

MAX_GAP = 4
COUNT_RE = re.compile(r"\[Server\] COUNT_([A-Z0-9]+)_(\S+)$")
MARK_RE = re.compile(r"\[Server\] (MARK_\S+)$")
TOTAL_RE = re.compile(r"total has (-?\d+) \[cnt\]")
PRESENT = "да"


def parse(path, label):
    lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    events = []
    for idx, ln in enumerate(lines):
        m = TOTAL_RE.search(ln)
        if m:
            events.append((idx, "total", m.group(1)))
            continue
        m = COUNT_RE.search(ln)
        if m:
            if label in ("ALL", m.group(1)):
                events.append((idx, "marker", m.group(2)))
            continue
        m = MARK_RE.search(ln)
        if m:
            events.append((idx, "marker", m.group(1)))

    used = set()
    res = {}
    for pos, (idx, kind, value) in enumerate(events):
        if kind != "marker":
            continue
        # Prefer the nearest value (previous or next) that is within MAX_GAP lines.
        candidates = []
        for j in range(pos - 1, -1, -1):
            if events[j][1] == "total" and j not in used and idx - events[j][0] <= MAX_GAP:
                candidates.append((idx - events[j][0], j, events[j][2]))
                break
        for j in range(pos + 1, len(events)):
            if events[j][1] == "total" and j not in used and events[j][0] - idx <= MAX_GAP:
                candidates.append((events[j][0] - idx, j, events[j][2]))
                break
        if candidates:
            _, j, val = min(candidates, key=lambda c: c[0])
            used.add(j)
            res[value] = val
        else:
            res[value] = PRESENT
    return res


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__.strip())
        raise SystemExit(2)
    result = parse(sys.argv[1], sys.argv[2])
    for key, value in result.items():
        print("%-34s %s" % (key, value))
