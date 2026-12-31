"""Extract COUNT_<LABEL>_<NAME> values from a scenario server log.

Scenarios print the scoreboard value and the marker in one of two orders:

    System chat: total has 49 [cnt]
    [Not Secure] [Server] COUNT_MOD_WITHER_CAGE_BRICKS_BEFORE

or (in scenario5.sh §A/§E):

    [Not Secure] [Server] COUNT_MOD_ITEM_ENTITIES
    System chat: total has 5 [cnt]

So each marker is paired with the nearest unused `total has N [cnt]` within
MAX_GAP lines, either before or after it. Do not assume a single order: the old
version of this script assumed "total has" always precedes the marker and
reported 0 instead of 5 for COUNT_MOD_ITEM_ENTITIES, and copied the previous
marker's value for SILVERFISH_ENTITIES_*.
"""

import re
import sys

MAX_GAP = 4
COUNT_RE = re.compile(r"\[Server\] COUNT_([A-Z]+)_(\S+)$")
TOTAL_RE = re.compile(r"total has (-?\d+) \[cnt\]")


def parse(path, label):
    lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    events = []
    for idx, ln in enumerate(lines):
        m = TOTAL_RE.search(ln)
        if m:
            events.append((idx, "total", m.group(1)))
            continue
        m = COUNT_RE.search(ln)
        if m and m.group(1) == label:
            events.append((idx, "marker", m.group(2)))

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
            res[value] = None
    return res


if __name__ == "__main__":
    r = parse(sys.argv[1], sys.argv[2])
    for k, v in r.items():
        print("%-30s %s" % (k, v))
