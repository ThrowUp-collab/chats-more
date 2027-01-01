#!/usr/bin/env python3
"""Static consistency check for no-griefing WITHOUT Java/Minecraft.

Catches the cheap breakages that do not need a build: mixin list vs files
on disk, fabric.mod.json cross-references, version strings drifting apart
between gradle.properties / build.gradle / fabric.mod.json.

Usage: python3 tools/check_static.py [path-to-no-griefing-dir]
Exit code 0 = all checks pass, 1 = at least one failure.
"""
import json
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent
failures = []


def check(label, ok, detail=""):
    print(f"[{'PASS' if ok else 'FAIL'}] {label}" + (f" -- {detail}" if detail and not ok else ""))
    if not ok:
        failures.append(label)


def load_json(rel):
    p = root / rel
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except Exception as e:  # noqa: BLE001 - report any parse problem as a check failure
        check(f"{rel} parses as JSON", False, str(e))
        return {}


mixins_cfg = load_json("src/main/resources/no_griefing.mixins.json")
fabric_mod = load_json("src/main/resources/fabric.mod.json")

# --- mixins.json <-> files on disk ---------------------------------------
listed = mixins_cfg.get("mixins", [])
pkg_dir = root / "src/main/java/dev/no_griefing/mixin"
files = sorted(p.stem for p in pkg_dir.glob("*.java")) if pkg_dir.is_dir() else []
check("mixin package dir exists", pkg_dir.is_dir(), str(pkg_dir))
check("every listed mixin has a .java file", all((pkg_dir / f"{m}.java").is_file() for m in listed),
      ", ".join(m for m in listed if not (pkg_dir / f"{m}.java").is_file()))
check("every .java file is listed in mixins.json", set(files) == set(listed),
      f"files={files} listed={listed}")
check("no duplicate mixin entries", len(listed) == len(set(listed)))
check("compatibilityLevel is JAVA_25", mixins_cfg.get("compatibilityLevel") == "JAVA_25",
      str(mixins_cfg.get("compatibilityLevel")))

# --- fabric.mod.json cross-references ------------------------------------
check("fabric.mod.json references the mixins config",
      "no_griefing.mixins.json" in fabric_mod.get("mixins", []), str(fabric_mod.get("mixins")))
main_class = (fabric_mod.get("entrypoints", {}).get("main") or [""])[0]
main_file = root / "src/main/java" / (main_class.replace(".", "/") + ".java")
check("main entrypoint class file exists", main_file.is_file(), str(main_file))
check("mod id matches mixin config id (if the config declares one)",
      mixins_cfg.get("id") in (None, fabric_mod.get("id")),
      f"mixins id={mixins_cfg.get('id')} fabric id={fabric_mod.get('id')}")

# --- version agreement -----------------------------------------------------
props = {}
props_path = root / "gradle.properties"
if props_path.is_file():
    for line in props_path.read_text(encoding="utf-8").splitlines():
        if "=" in line and not line.strip().startswith("#"):
            k, v = line.split("=", 1)
            props[k.strip()] = v.strip()
build_gradle = (root / "build.gradle").read_text(encoding="utf-8") if (root / "build.gradle").is_file() else ""

depends = fabric_mod.get("depends", {})
mc_dep = depends.get("minecraft", "")
check("minecraft version: gradle.properties == fabric.mod.json depends",
      props.get("minecraft_version") == mc_dep,
      f"gradle={props.get('minecraft_version')} fabric={mc_dep}")
check("java 25 everywhere (release in build.gradle, depends >=25)",
      "release = 25" in build_gradle and depends.get("java") == ">=25",
      f"depends.java={depends.get('java')}")
check("mod version placeholder in fabric.mod.json is expanded by processResources",
      fabric_mod.get("version") == "${version}" and "expand version" in build_gradle,
      f"fabric version={fabric_mod.get('version')}")
check("gradle.properties declares a mod version", bool(props.get("version")), str(props.get("version")))

# --- test scenarios present where docs say they are ------------------------
scenarios = root / "tests" / "scenarios"
for name in ("scenario.sh", "scenario2.sh", "scenario3.sh", "scenario4.sh",
             "scenario5.sh", "scenario6.sh", "scenario7.sh"):
    check(f"test scenario present: {name}", (scenarios / name).is_file())
for name in ("probe5.sh", "probe5b.sh", "probe5c.sh"):
    check(f"probe kept as evidence: {name}", (scenarios / name).is_file())
check("portable lava/burn A-B script present: ab_lava.py", (root / "tests" / "ab_lava.py").is_file())

# --- live evidence directories the documents point at ---------------------
for rel in ("tests/logs/live-2026-12-31", "tests/logs/live-2027-01-01"):
    check(f"live log directory present: {rel}", (root / rel).is_dir())
for rel in ("docs/NEXT-AGENT-2026-12-31.md", "docs/reports/LAVA-1.0.4-REPORT.md",
            "docs/audit-2027-01-01-chat10.md", "docs/audit-2027-01-01-chat11.md"):
    check(f"document present: {rel}", (root / rel).is_file())

print()
if failures:
    print(f"FAILED: {len(failures)} check(s): {failures}")
    sys.exit(1)
print(f"OK: all static checks passed ({len(listed)} mixins, version {props.get('version')}, MC {props.get('minecraft_version')})")
