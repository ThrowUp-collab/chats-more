#!/bin/bash
# scenario4.sh LABEL   (LABEL = MOD or VANILLA, printed into every marker)
#
# Discriminating A/B scenario for no-griefing 1.0.1/1.0.2 verification.
# Designed 31.12.2026 in a sandbox WITHOUT Java/Minecraft; NOT YET RUN anywhere.
# First run MUST be the VANILLA control: every "positive control" below
# (fire age advances, creeper destroys dirt, leaves burn, enderman steals,
# silverfish infests, redstone primes TNT) has to trigger in vanilla, or the
# corresponding MOD result is INVALID, not PASS.
#
# Why this differs from scenario2/3 (whose fire/enderman fixtures were INVALID
# because vanilla also did nothing in 100-120 s):
#  - creeper counts DIRT (blast resistance 0.5), not stone (6.0);
#  - fire fuel is persistent oak LEAVES (flammability 60), not oak planks (5);
#  - endermen: 8 mobs, night + roof (no daylight teleport-away), repeated
#    teleport-resets onto the fixture, 120 s;
#  - silverfish: 6 mobs on stone with teleport-resets, 120 s;
#  - explicit test-only gamerules (doFireTick true, mobGriefing true,
#    daylight frozen at midnight) so the *environment* cannot silently
#    disable the vanilla behaviour under test. The mod itself needs none
#    of these; they only make the vanilla control trigger reliably.
#
# Server console is fed through a named pipe, same harness as before:
#   NG_FIFO=/path/to/stdin.fifo ./scenario4.sh MOD
# Default path is kept for compatibility with the previous session.
#
# Runtime: ~6-7 minutes per mode. World must be fresh or cleaned between
# modes; fixtures below occupy x/z 400..500 / 400..440, y=99..104.
set -u
L=${1:-}
if [ -z "$L" ]; then echo "usage: NG_FIFO=... $0 MOD|VANILLA" >&2; exit 2; fi
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
[ -p "$F" ] || { echo "ERROR: $F is not a fifo - start the server with stdin from this fifo first (see PLAN.md Phase 0)" >&2; exit 2; }
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
# count X1 X2 Y BLOCK Z1 Z2 LABEL  (position-by-position, NOT clone...filtered:
# clone returns the region VOLUME, which proved nothing in scenario.sh)
count(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.05
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5
}
say(){ c "say $1" 0.4; }

# ---------- clean slate + deterministic test environment ----------
c "kill @e[type=enderman]" 0.5; c "kill @e[type=creeper]" 0.5
c "kill @e[type=silverfish]" 0.5; c "kill @e[type=tnt]" 0.5
c "gamerule doFireTick true" 0.5
c "gamerule mobGriefing true" 0.5
c "gamerule doDaylightCycle false" 0.5
c "gamerule randomTickSpeed 3" 0.5
c "time set midnight" 0.5
c "scoreboard objectives add cnt dummy" 0.5
c "forceload add 400 400 500 440" 3

# ---------- POSITIVE TICK CONTROL: fire ageing ----------
# Vanilla: a fire block on stone ages 0->15 (scheduled ticks) in ~30-60 s.
# MOD run: absence of POSITIVE_FIRE_AGE15 may indicate the known suspected
# FireBlockMixin redirect problem (PLAN.md Phase 1a) - record, do not hide.
c "fill 408 100 408 412 100 412 minecraft:stone" 0.8
c "setblock 410 101 410 minecraft:fire" 0.5
say "PROBE_FIRE_PLACED"
for i in $(seq 1 12); do
  sleep 5
  c "execute if block 410 101 410 minecraft:fire[age=15] run say POSITIVE_FIRE_AGE15_SEEN" 0.4
done

# ---------- CREEPER (normal) on dirt + damage-preservation probe ----------
# Platform: dirt y=100 on stone y=99, x420..432 z400..412. Iron golem victim
# 4 blocks away: vanilla/mod must damage it equally (HP 100 -> ~65).
c "fill 420 99 420 432 99 412 minecraft:stone" 0.8
c "fill 420 100 420 432 100 412 minecraft:dirt" 0.8
c "kill @e[type=iron_golem]" 0.4
c "summon iron_golem 430 101 406 {PersistenceRequired:1b}" 0.6
count 420 432 100 minecraft:dirt 400 412 CREEPER_BEFORE
c "summon creeper 426 101 406 {ignited:1b,ExplosionRadius:3b,Fuse:0s}" 0.8
sleep 8
count 420 432 100 minecraft:dirt 400 412 CREEPER_AFTER
c "data get entity @e[type=iron_golem,x=430,y=101,z=406,distance=3,limit=1] Health" 0.8
say "GOLEM_HP_AFTER_CREEPER_ABOVE"

# ---------- CHARGED CREEPER on dirt ----------
# VERIFY before trusting: NBT field name for charged creeper in 26.4.1
# (expected "powered:1b" - confirm in decompiled Creeper class, PLAN Phase 1).
c "fill 440 99 440 452 99 412 minecraft:stone" 0.8
c "fill 440 100 440 452 100 412 minecraft:dirt" 0.8
count 440 452 100 minecraft:dirt 400 412 CHARGED_BEFORE
c "summon creeper 446 101 406 {ignited:1b,ExplosionRadius:6b,Fuse:0s,powered:1b}" 0.8
sleep 8
count 440 452 100 minecraft:dirt 400 412 CHARGED_AFTER

# ---------- Long parallel section: fire / enderman / silverfish / TNT-fire ----------
# FIRE on persistent leaves (flammability 60, no decay): x420..426 z420..426 y100
c "fill 420 99 420 426 99 426 minecraft:stone" 0.8
c "fill 420 100 420 426 100 426 minecraft:oak_leaves[persistent=true]" 0.8
count 420 426 100 minecraft:oak_leaves 420 426 LEAVES_BEFORE
c "setblock 423 101 423 minecraft:fire" 0.5

# ENDERMAN TAKE: sheltered grass 9x9 (roof blocks daylight teleport), x440..448 z420..428
c "fill 440 99 440 448 99 428 minecraft:stone" 0.8
c "fill 440 100 440 448 100 428 minecraft:grass_block" 0.8
c "fill 440 104 420 448 104 428 minecraft:stone" 0.8
count 440 448 100 minecraft:grass_block 420 428 ENDERGRASS_BEFORE
c "summon enderman 442 101 422 {PersistenceRequired:1b}" 0.4
c "summon enderman 444 101 424 {PersistenceRequired:1b}" 0.4
c "summon enderman 446 101 426 {PersistenceRequired:1b}" 0.4
c "summon enderman 443 101 427 {PersistenceRequired:1b}" 0.4
c "summon enderman 447 101 423 {PersistenceRequired:1b}" 0.4
c "summon enderman 442 101 428 {PersistenceRequired:1b}" 0.4
c "summon enderman 448 101 425 {PersistenceRequired:1b}" 0.4
c "summon enderman 445 101 421 {PersistenceRequired:1b}" 0.4

# ENDERMAN LEAVE: endermen already carrying stone over a stone floor, x460..468 z420..428
c "fill 460 100 460 468 100 428 minecraft:stone" 0.8
count 460 468 101 minecraft:stone 420 428 PLACEDSTONE_BEFORE
c "summon enderman 462 101 422 {PersistenceRequired:1b,carriedBlock:{Name:\"minecraft:stone\"}}" 0.4
c "summon enderman 464 101 424 {PersistenceRequired:1b,carriedBlock:{Name:\"minecraft:stone\"}}" 0.4
c "summon enderman 466 101 426 {PersistenceRequired:1b,carriedBlock:{Name:\"minecraft:stone\"}}" 0.4
c "summon enderman 463 101 427 {PersistenceRequired:1b,carriedBlock:{Name:\"minecraft:stone\"}}" 0.4

# SILVERFISH MERGE: 6 silverfish on a stone platform, x480..488 z400..408 y100
c "fill 480 99 480 488 99 408 minecraft:stone" 0.8
c "fill 480 100 480 488 100 408 minecraft:stone" 0.8
count 480 488 100 minecraft:infested_stone 400 408 INFESTED_BEFORE
c "summon silverfish 482 101 402 {PersistenceRequired:1b}" 0.3
c "summon silverfish 484 101 404 {PersistenceRequired:1b}" 0.3
c "summon silverfish 486 101 406 {PersistenceRequired:1b}" 0.3
c "summon silverfish 483 101 407 {PersistenceRequired:1b}" 0.3
c "summon silverfish 487 101 403 {PersistenceRequired:1b}" 0.3
c "summon silverfish 485 101 405 {PersistenceRequired:1b}" 0.3

# TNT + FIRE ADJACENT (variant A negative side): dirt x460..466 z400..406,
# TNT block at 463,101,403, fire on the dirt at 462,101,403.
c "fill 460 99 460 466 99 406 minecraft:stone" 0.8
c "fill 460 100 460 466 100 406 minecraft:dirt" 0.8
c "setblock 463 101 403 minecraft:tnt" 0.5
c "setblock 462 101 403 minecraft:fire" 0.5
count 460 466 100 minecraft:dirt 400 406 TNTFIRE_DIRT_BEFORE

# TNT + REDSTONE (positive control, must work in BOTH modes): dirt x480..486 z420..426
c "fill 480 99 480 486 99 426 minecraft:stone" 0.8
c "fill 480 100 480 486 100 426 minecraft:dirt" 0.8
c "setblock 483 101 423 minecraft:tnt" 0.5
count 480 486 100 minecraft:dirt 420 426 TNTRED_DIRT_BEFORE
c "setblock 484 101 423 minecraft:redstone_block" 0.5

# 120 s parallel wait with periodic teleport-resets so endermen/silverfish
# stay on their fixtures instead of wandering away (previous failure mode).
for i in $(seq 1 24); do
  sleep 5
  c "tp @e[type=enderman,x=444,y=101,z=424,distance=10] 444 101 424" 0.2
  c "tp @e[type=enderman,x=464,y=101,z=424,distance=10] 464 101 424" 0.2
  c "tp @e[type=silverfish,x=484,y=101,z=404,distance=12] 484 101 404" 0.2
done

# ---------- after-counts ----------
count 420 426 100 minecraft:oak_leaves 420 426 LEAVES_AFTER120S
count 440 448 100 minecraft:grass_block 420 428 ENDERGRASS_AFTER120S
c "data get entity @e[type=enderman,x=444,y=101,z=424,distance=10,limit=1] carriedBlock" 0.6
say "ENDERMAN_CARRIEDBLK_ABOVE"
count 460 468 101 minecraft:stone 420 428 PLACEDSTONE_AFTER120S
count 480 488 100 minecraft:infested_stone 400 408 INFESTED_AFTER120S
c "execute if block 483 101 423 minecraft:tnt run say TNTFIRE_TNT_REMAINS" 0.5
c "execute if block 483 101 423 minecraft:air run say TNTFIRE_TNT_GONE" 0.5
count 460 466 100 minecraft:dirt 400 406 TNTFIRE_DIRT_AFTER120S
count 480 486 100 minecraft:dirt 420 426 TNTRED_DIRT_AFTER

# ---------- cleanup ----------
c "kill @e[type=enderman]" 0.4; c "kill @e[type=silverfish]" 0.4
c "kill @e[type=iron_golem]" 0.4
c "forceload remove 400 400 500 440" 0.5
say "SCENARIO4_${L}_DONE"
c "gamerule doDaylightCycle true" 0.3
