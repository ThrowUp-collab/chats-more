#!/usr/bin/env python3
"""Check that the shipped JAR really matches the sources (no Java needed).

`check_static.py` proves the sources agree with each other. It says nothing
about `artifacts/*.jar`, yet the JAR is what the owner puts into `mods/`. If
someone edits a mixin (or deletes one) and forgets to rebuild, every document
still looks fine while the shipped mod keeps the old behaviour - the worst
possible failure for this repository.

What this script compares for `artifacts/no-griefing-<version>.jar`:
  * `fabric.mod.json` inside the JAR vs the source file, after expanding the
    `${version}` placeholder the Gradle build substitutes;
  * `no_griefing.mixins.json` inside the JAR vs the source file (byte identical);
  * the class entries under `dev/no_griefing/` vs the source tree: exactly one
    class per mixin in the config plus the entrypoint class, nothing extra
    (catches a leftover class of a deleted mixin, e.g. `LavaFluidMixin`);
  * the SHA-256 of the JAR against the table in `artifacts/README.md`.

Other historical JARs are only checksummed against `artifacts/README.md`.

Usage: python3 no-griefing/tools/check_artifact.py [path-to-no-griefing-dir]
Exit code 0 = all checks pass, 1 = at least one failure.
"""
import hashlib
import json
import pathlib
import re
import sys
import zipfile

root = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent
failures = []


def check(label, ok, detail=""):
    print(f"[{'PASS' if ok else 'FAIL'}] {label}" + (f" -- {detail}" if detail and not ok else ""))
    if not ok:
        failures.append(label)


props = {}
props_path = root / "gradle.properties"
for line in props_path.read_text(encoding="utf-8").splitlines():
    if "=" in line and not line.strip().startswith("#"):
        k, v = line.split("=", 1)
        props[k.strip()] = v.strip()
version = props.get("version", "")

artifacts_dir = root / "artifacts"
current = artifacts_dir / f"no-griefing-{version}.jar"
src_resources = root / "src/main/resources"
src_java = root / "src/main/java"

if not current.is_file():
    check(f"current artifact exists: artifacts/no-griefing-{version}.jar", False, str(current))
    print(f"\nFAILED: {len(failures)} check(s): {failures}")
    sys.exit(1)

with zipfile.ZipFile(current) as jar:
    names = jar.namelist()
    jar_fabric = json.loads(jar.read("fabric.mod.json"))
    jar_mixins = jar.read("no_griefing.mixins.json")
    jar_classes = sorted(n for n in names if n.startswith("dev/no_griefing/") and n.endswith(".class"))

# --- fabric.mod.json: version placeholder expanded, rest unchanged ---------
src_fabric_text = (src_resources / "fabric.mod.json").read_text(encoding="utf-8")
expected_fabric = json.loads(src_fabric_text.replace("${version}", version))
check(f"JAR fabric.mod.json declares version {version}",
      jar_fabric.get("version") == version, str(jar_fabric.get("version")))
check("JAR fabric.mod.json equals the source file with ${version} expanded",
      jar_fabric == expected_fabric,
      "differs: " + ", ".join(sorted(k for k in set(jar_fabric) | set(expected_fabric)
                                     if jar_fabric.get(k) != expected_fabric.get(k))))

# --- mixins config --------------------------------------------------------
src_mixins = (src_resources / "no_griefing.mixins.json").read_bytes()
check("JAR no_griefing.mixins.json is byte identical to the source",
      jar_mixins == src_mixins,
      "the config was edited after the last build")
mixins = json.loads(src_mixins).get("mixins", [])

# --- classes --------------------------------------------------------------
expected_classes = sorted([f"dev/no_griefing/mixin/{m}.class" for m in mixins]
                          + ["dev/no_griefing/NoGriefing.class"])
extra = sorted(set(jar_classes) - set(expected_classes))
missing = sorted(set(expected_classes) - set(jar_classes))
check("JAR contains exactly one class per source mixin (+ entrypoint)",
      not extra and not missing,
      f"extra={extra} missing={missing}")
check(f"JAR contains no leftover class of a removed mixin (checked {len(jar_classes)} classes)",
      not any(name.endswith("LavaFluidMixin.class") for name in jar_classes))

# --- checksums of every shipped JAR vs artifacts/README.md ----------------
readme = (artifacts_dir / "README.md").read_text(encoding="utf-8")
documented = dict(re.findall(r"`(no-griefing-[0-9.]+\.jar)`\s*\|[^|]*\|\s*`([0-9a-f]{64})`", readme))
undocumented, mismatched = [], []
for jar_path in sorted(artifacts_dir.glob("no-griefing-*.jar")):
    sha = hashlib.sha256(jar_path.read_bytes()).hexdigest()
    if jar_path.name not in documented:
        undocumented.append(jar_path.name)
    elif documented[jar_path.name] != sha:
        mismatched.append(f"{jar_path.name}: README {documented[jar_path.name][:12]}… != file {sha[:12]}…")
check("every shipped JAR has its SHA-256 in artifacts/README.md", not undocumented,
      ", ".join(undocumented))
check("documented SHA-256 values match the files on disk", not mismatched, "; ".join(mismatched))

print()
if failures:
    print(f"FAILED: {len(failures)} check(s): {failures}")
    sys.exit(1)
print(f"OK: artifacts match the sources ({current.name}, {len(jar_classes)} classes, "
      f"{len(documented)} checksums verified)")
