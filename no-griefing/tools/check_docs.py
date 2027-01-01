#!/usr/bin/env python3
"""Documentation consistency check for no-griefing (no Java, no Minecraft).

The repository's main failure mode is not broken code, it is documentation that
silently drifts away from the artifacts: a JAR rebuilt under a new version, a
chat export dropped into `chats/` but never added to the index, a "20 mixins"
line left behind after a mixin was deleted. Those are exactly the things a human
reading the report cannot notice but which make the report useless.

Checks:
  1. `chats/README.md` lists exactly the chat exports present in `chats/`;
  2. `docs/INDEX.md` mentions every document that lives in `docs/`;
  3. the current version from `gradle.properties` is named in every status
     document (root README, AGENTS.md, no-griefing/README.md, CHANGELOG.md,
     docs/INDEX.md, artifacts/README.md);
  4. the SHA-256 of `artifacts/no-griefing-<version>.jar` is the SHA quoted in
     root README.md, AGENTS.md, no-griefing/CHANGELOG.md and artifacts/README.md;
  5. every "N миксинов"/"N mixins" claim about the CURRENT version matches the
     number of mixins in `no_griefing.mixins.json`. Lines that name an older
     version (1.0.0–1.0.3) and the older CHANGELOG sections are exempt: they
     describe past releases on purpose;
  6. no document refers to a chat export by number that does not exist.

Usage: python3 no-griefing/tools/check_docs.py [path-to-no-griefing-dir]
Exit code 0 = all checks pass, 1 = at least one failure.
"""
import hashlib
import json
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent
repo = root.parent
failures = []

# Documents that describe the CURRENT state and therefore have to name it.
STATUS_DOCS = [
    repo / "README.md",
    repo / "AGENTS.md",
    root / "README.md",
    root / "CHANGELOG.md",
    root / "docs" / "INDEX.md",
    root / "docs" / "NEXT-AGENT-2026-12-31.md",
    root / "artifacts" / "README.md",
    root / "tools" / "README.md",
    root / "tests" / "logs" / "README.md",
    root / "tests" / "scenarios" / "README.md",
    root / "chats" / "README.md",
]
# Documents that must quote the checksum of the current JAR.
CHECKSUM_DOCS = [
    repo / "README.md",
    repo / "AGENTS.md",
    root / "CHANGELOG.md",
    root / "artifacts" / "README.md",
]


def check(label, ok, detail=""):
    print(f"[{'PASS' if ok else 'FAIL'}] {label}" + (f" -- {detail}" if detail and not ok else ""))
    if not ok:
        failures.append(label)


def read(path):
    return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else ""


def changelog_history_lines(text):
    """Line numbers of CHANGELOG sections that describe a previous release."""
    out, current_is_newest = set(), False
    for lineno, line in enumerate(text.splitlines(), start=1):
        if line.startswith("## "):
            current_is_newest = False
        elif line.startswith("## " + props.get("version", "\0")):
            current_is_newest = True
        if not current_is_newest:
            out.add(lineno)
    return out


props = {}
for line in read(root / "gradle.properties").splitlines():
    if "=" in line and not line.strip().startswith("#"):
        k, v = line.split("=", 1)
        props[k.strip()] = v.strip()
version = props.get("version", "")
mc_version = props.get("minecraft_version", "")
old_versions = sorted({v for v in re.findall(r"\b1\.0\.[0-9]+\b", "\n".join(read(p) for p in STATUS_DOCS))
                       if v != version})

mixins_cfg = json.loads(read(root / "src/main/resources/no_griefing.mixins.json") or "{}")
mixins = mixins_cfg.get("mixins", [])

# --- 1. chat exports <-> chats/README.md -----------------------------------
chats_dir = root / "chats"
chat_files = sorted(p.name for p in chats_dir.glob("*.json"))
chats_index = read(chats_dir / "README.md")
missing_in_index = [f for f in chat_files if f not in chats_index]
check("every chat export is listed in chats/README.md", not missing_in_index, ", ".join(missing_in_index))
listed_chats = set(re.findall(r"`(\d\d-[^`]+\.json)`", chats_index))
check("chats/README.md does not list missing exports",
      listed_chats <= set(chat_files),
      ", ".join(sorted(listed_chats - set(chat_files))))

# --- 2. docs/ <-> docs/INDEX.md -------------------------------------------
docs_dir = root / "docs"
doc_files = sorted(p.relative_to(docs_dir).as_posix() for p in docs_dir.rglob("*.md"))
index_text = read(docs_dir / "INDEX.md")
unindexed = [f for f in doc_files
             if f != "INDEX.md"
             and f not in index_text
             and pathlib.PurePosixPath(f).name not in index_text]
check("docs/INDEX.md mentions every document in docs/", not unindexed, ", ".join(unindexed))

# --- 3. current version is named in every status document ------------------
version_offenders = [str(p.relative_to(repo)) for p in STATUS_DOCS if read(p) and version not in read(p)]
check(f"current version {version} is named in every status document",
      not version_offenders, ", ".join(version_offenders))

# --- 4. JAR checksum -------------------------------------------------------
jar = root / "artifacts" / f"no-griefing-{version}.jar"
if jar.is_file():
    sha = hashlib.sha256(jar.read_bytes()).hexdigest()
    sha_offenders = [str(p.relative_to(repo)) for p in CHECKSUM_DOCS if sha not in read(p)]
    check(f"SHA-256 of no-griefing-{version}.jar is quoted in README/AGENTS/CHANGELOG/artifacts",
          not sha_offenders, f"{sha} missing in: " + ", ".join(sha_offenders))
else:
    check(f"artifact for the current version exists ({jar.name})", False, str(jar))

# --- 5. mixin count --------------------------------------------------------
count_re = re.compile(r"\b(\d+)\s*(?:миксин|mixin)")
wrong_counts = []
for path in STATUS_DOCS:
    text = read(path)
    history = changelog_history_lines(text) if path.name == "CHANGELOG.md" else set()
    for lineno, line in enumerate(text.splitlines(), start=1):
        if lineno in history:
            continue
        if any(old in line for old in old_versions):
            continue
        for m in count_re.finditer(line):
            n = int(m.group(1))
            if n != len(mixins):
                wrong_counts.append(f"{path.relative_to(repo)}:{lineno} says {n}, actual {len(mixins)}")
check(f"all 'N mixins' claims about {version} are {len(mixins)}", not wrong_counts,
      "; ".join(wrong_counts))

# --- 6. chat cross-references ---------------------------------------------
chat_numbers = {int(name[:2]) for name in chat_files}
refs = set()
for path in STATUS_DOCS:
    for m in re.finditer(r"`(\d\d)-[^`]*\.json`", read(path)):
        refs.add(int(m.group(1)))
check("every referenced chat number exists in chats/", refs <= chat_numbers,
      f"missing: {sorted(refs - chat_numbers)}")

print()
if failures:
    print(f"FAILED: {len(failures)} check(s): {failures}")
    sys.exit(1)
print(f"OK: docs consistent (version {version}, {len(mixins)} mixins, {len(chat_files)} chat exports)")
