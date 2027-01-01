#!/usr/bin/env python3
"""Live A/B check of scenario5 §C (lava next to wooden house) + §D TNT + fire burn-out.
Runs the real MC 26.4.1 Fabric server with the given mods/ state."""
import os, re, shutil, subprocess, sys, time
from pathlib import Path

# Portable paths: set LAVA_WORK, FABRIC_SERVER_DIR and JAVA (or JAVA_HOME).
BASE = Path(__file__).resolve().parent
ROOT = Path(os.environ.get("LAVA_WORK", str(BASE.parent / "work"))).resolve()
FAB = Path(os.environ.get("FABRIC_SERVER_DIR", str(ROOT / "fabric"))).resolve()
_JAVA_HOME = os.environ.get("JAVA_HOME")
JDK = os.environ.get("JAVA") or (str(Path(_JAVA_HOME) / "bin/java") if _JAVA_HOME else shutil.which("java"))

def wait_for_done(log, timeout=90):
    t0 = time.time()
    while time.time() - t0 < timeout:
        if os.path.exists(log):
            s = open(log, errors="replace").read()
            if "Done (" in s:
                return True
        time.sleep(0.5)
    return False

def run(label, mods, section_c=True, section_d=True, section_burn=True):
    srv = os.path.join(ROOT, "ab", label)
    if os.path.exists(srv):
        shutil.rmtree(srv)
    os.makedirs(os.path.join(srv, "mods"))
    for m in mods:
        shutil.copy(m, os.path.join(srv, "mods", os.path.basename(m)))
    shutil.copy(os.path.join(FAB, "fabric-server-launch.jar"), srv)
    shutil.copy(os.path.join(FAB, "server.jar"), srv)
    shutil.copytree(os.path.join(FAB, "libraries"), os.path.join(srv, "libraries"))
    open(os.path.join(srv, "eula.txt"), "w").write("eula=true\n")
    open(os.path.join(srv, "server.properties"), "w").write(
        "online-mode=false\nport=25567\nmax-tick-time=-1\npause-when-empty-seconds=-1\n"
    )
    log = os.path.join(ROOT, "ab", label + ".log")
    if not JDK:
        raise SystemExit("Set JAVA or JAVA_HOME to a JDK 25 installation")
    p = subprocess.Popen([JDK, "-Xmx1G", "-jar", "fabric-server-launch.jar", "nogui"],
                         cwd=srv, stdin=subprocess.PIPE, stdout=open(log, "wb"),
                         stderr=subprocess.STDOUT, text=True, bufsize=1)
    def c(cmd, wait=0.35):
        p.stdin.write(cmd + "\n")
        p.stdin.flush()
        time.sleep(wait)
    def say(tag, wait=0.35):
        c("say MARK_" + tag, wait)
    def count(x1, x2, y, block, z1, z2, tag):
        c("scoreboard players set total cnt 0", 0.25)
        for x in range(x1, x2 + 1):
            for z in range(z1, z2 + 1):
                c(f"execute if block {x} {y} {z} {block} run scoreboard players add total cnt 1", 0.015)
        c("scoreboard players get total cnt", 0.4)
        say(tag)
    def count3(x1, x2, y1, y2, z1, z2, block, tag):
        c("scoreboard players set total cnt 0", 0.25)
        for x in range(x1, x2 + 1):
            for y in range(y1, y2 + 1):
                for z in range(z1, z2 + 1):
                    c(f"execute if block {x} {y} {z} {block} run scoreboard players add total cnt 1", 0.015)
        c("scoreboard players get total cnt", 0.4)
        say(tag)

    if not wait_for_done(log):
        print("SERVER FAILED TO START", label)
        p.terminate()
        return
    print("server up:", label, flush=True)

    c("gamerule random_tick_speed 3", 0.4)
    c("gamerule fire_spread_radius_around_player -1", 0.4)
    c("time set midnight", 0.4)
    c("time pause", 0.4)
    c("scoreboard objectives add cnt dummy", 0.4)
    c("forceload add 500 400 570 460", 2.0)

    if section_c:
        c("fill 546 99 398 566 99 414 minecraft:stone", 0.6)
        c("fill 548 100 400 564 100 412 minecraft:oak_planks", 0.6)
        c("fill 548 101 400 564 101 412 minecraft:oak_planks", 0.6)
        c("fill 548 102 400 564 102 minecraft:oak_planks", 0.6)
        c("fill 549 100 401 563 101 411 minecraft:air", 0.7)
        count(548, 564, 100, "minecraft:oak_planks", 400, 412, "C_PLANKS_BEFORE")
        c("setblock 549 100 406 minecraft:lava", 0.5)
        c("setblock 549 100 409 minecraft:lava", 0.5)
        say("C_LAVA_PLACED")
        # sample fire across the window with bounded command count
        for t in (5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 60, 75, 90):
            time.sleep(5 if t == 5 else 5 if t <= 50 else (10 if t <= 75 else 15))
            c("scoreboard players set total cnt 0", 0.2)
            for x in range(549, 564):
                for z in range(401, 412):
                    c(f"execute if block {x} 100 {z} minecraft:fire run scoreboard players add total cnt 1", 0.01)
                    c(f"execute if block {x} 101 {z} minecraft:fire run scoreboard players add total cnt 1", 0.01)
            c("scoreboard players get total cnt", 0.3)
            say(f"C_FIRE_T{t}")
        count(548, 564, 100, "minecraft:oak_planks", 400, 412, "C_PLANKS_AFTER")
        c("fill 546 99 398 566 105 414 minecraft:air", 0.6)

    if section_d:
        c("fill 500 99 426 518 99 440 minecraft:stone", 0.6)
        c("fill 500 100 426 518 100 440 minecraft:dirt", 0.6)
        c("fill 500 101 426 518 104 440 minecraft:air", 0.7)
        count(500, 518, 100, "minecraft:dirt", 426, 440, "D_DIRT_BEFORE")
        c("setblock 506 101 432 minecraft:tnt", 0.4)
        c("fill 512 101 434 512 103 436 minecraft:oak_planks", 0.5)
        c("data get entity @e[type=zombie,tag=ngowner,limit=1] UUID", 0.3)
        c("summon zombie 502 101 428 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngowner\"]}", 0.5)
        c("data get entity @e[type=zombie,tag=ngowner,limit=1] UUID", 0.8)
        time.sleep(0.5)
        txt = open(log, errors="replace").read()
        mm = re.findall(r"entity data: \[I;([^\]]+)\]", txt)
        uuid = mm[-1] if mm else None
        say("D_OWNER_" + str(uuid))
        if uuid:
            c(f"summon minecraft:small_fireball 506 101 427 {{Owner:[I;{uuid}],Motion:[0.0,0.0,0.55]}}", 0.6)
            say("D_FIREBALL_AT_TNT_LAUNCHED")
            for _ in range(6):
                time.sleep(1)
                c("execute unless block 506 101 432 minecraft:tnt run say MARK_D_TNT_GONE", 0.12)
            c(f"summon minecraft:small_fireball 512 101 430 {{Owner:[I;{uuid}],Motion:[0.0,0.0,0.55]}}", 0.6)
            say("D_FIREBALL_AT_PLANKS_LAUNCHED")
            for _ in range(6):
                time.sleep(1)
                c("execute if block 512 101 433 minecraft:fire run say MARK_D_FIRE_ON_PLANKS", 0.12)
        count(500, 518, 100, "minecraft:dirt", 426, 440, "D_DIRT_AFTER")
        count(500, 518, 100, "minecraft:fire", 426, 440, "D_FIRE_Y100")
        count(500, 518, 101, "minecraft:fire", 426, 440, "D_FIRE_Y101")
        c("execute if block 506 101 432 minecraft:tnt run say MARK_D_TNT_REMAINS", 0.3)
        count3(512, 512, 101, 103, 434, 436, "minecraft:oak_planks", "D_PLANKS_AFTER")
        c("kill @e[type=zombie,tag=ngowner]", 0.3)

    if section_burn:
        # Valid-fire fixture like scenario7: fire on oak planks, leaves wall
        # two blocks away. Stone without flammable neighbours is a different
        # vanilla case and would disappear after age > 3, not a burn-out test.
        c("fill 530 99 430 534 99 434 minecraft:stone", 0.5)
        c("fill 530 100 430 534 100 434 minecraft:oak_planks", 0.5)
        c("fill 530 101 430 534 104 434 minecraft:air", 0.5)
        c("fill 534 101 430 534 101 434 minecraft:oak_leaves[persistent=true]", 0.5)
        count(530, 534, 100, "minecraft:oak_planks", 430, 434, "BURN_PLANKS_BEFORE")
        c("setblock 532 101 432 minecraft:fire", 0.4)
        c("execute if block 532 101 432 minecraft:fire run say MARK_BURN_FIRE_PLACED", 0.3)
        for t in range(5, 121, 5):
            time.sleep(5)
            c("execute if block 532 101 432 minecraft:fire run say MARK_BURN_FIRE_ALIVE", 0.12)
            c("execute if block 532 101 432 minecraft:fire[age=15] run say MARK_BURN_FIRE_AGE15", 0.12)
            c("execute unless block 532 101 432 minecraft:fire run say MARK_BURN_FIRE_OUT", 0.12)
            say(f"BURN_CHECK_T{t}")
        count(530, 534, 100, "minecraft:oak_planks", 430, 434, "BURN_PLANKS_AFTER")

    p.stdin.write("stop\n")
    p.stdin.flush()
    try:
        p.wait(timeout=20)
    except subprocess.TimeoutExpired:
        p.terminate()
    print("done:", label, log, flush=True)

if __name__ == "__main__":
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    if which in ("all", "vanilla"):
        run("VANILLA", [], section_burn=False)
    if which in ("all", "103"):
        run("MOD103", [os.environ.get("LAVA_MOD_103", str(BASE.parent / "repo-main/no-griefing/artifacts/no-griefing-1.0.3.jar"))], section_burn=True)
    if which in ("all", "104"):
        run("MOD104", [os.environ.get("LAVA_MOD_104", str(BASE.parent / "artifacts/no-griefing-1.0.4.jar"))], section_burn=True)
