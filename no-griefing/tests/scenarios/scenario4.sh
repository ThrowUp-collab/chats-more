#!/bin/bash
# scenario4.sh LABEL   (LABEL = MOD or VANILLA, printed into every marker)
#
# Discriminating A/B scenario for no-griefing 1.0.1/1.0.2 verification.
# Designed 31.12.2026; REWRITTEN for MC 26.4.1 and RUN 31.12.2026 as
# VANILLA -> MOD on fresh worlds (results: docs/HANDOFF.md, logs:
# tests/logs/). Every improvement below came from those live runs.
# First run MUST be the VANILLA control: every "positive control" below
# (fire age advances, creeper destroys dirt, leaves burn, enderman steals,
# silverfish infests, redstone primes TNT) has to trigger in vanilla, or the
# corresponding MOD result is INVALID, not PASS.
#
# Why this differs from scenario2/3 (whose fire/enderman fixtures were INVALID
# because vanilla also did nothing in 100-120 s):
#  - creeper counts DIRT (blast resistance 0.5), not stone (6.0);
#  - fire fuel is persistent oak LEAVES (flammability 60), not oak planks (5);
#  - endermen TAKE: 8 mobs in a PIT one block below the grass level, night +
#    roof, teleport-resets to distinct pit spots, 120 s. Geometry matters:
#    decompiled EndermanTakeBlockGoal.tick() targets yt=floor(mobY+rand*3),
#    i.e. blocks at feet level and above - an enderman standing ON TOP of
#    grass (feet Y=101 over grass y=100) targets y=101..103 air and can never
#    take the grass below. Hence the pit (feet Y=100, grass at y=100 beside).
#  - silverfish: 6 mobs on stone with teleport-resets, 120 s;
#  - explicit test-only environment (gamerule mob_griefing true,
#    random_tick_speed 3, clock frozen at midnight via `time pause`) so the
#    *environment* cannot silently disable the vanilla behaviour under test.
#    NOTE for MC 26.4.1: gamerule ids are snake_case and there is NO
#    doFireTick / doDaylightCycle gamerule anymore (verified live + in
#    GameRules class strings); the old camelCase commands error out with
#    "Incorrect argument". The mod itself needs none of these settings;
#    they only make the vanilla control trigger reliably.
#  - CRITICAL: `gamerule fire_spread_radius_around_player -1` must be set.
#    In 26.4.1 doFireTick was replaced by this radius rule (default 128):
#    FireBlock.tick() returns immediately unless canSpreadFireAround(pos),
#    which is false everywhere when no player is within the radius. On a
#    playerless console server fire therefore NEVER ages, spreads or primes
#    TNT (verified in bytecode + empirically: age stuck at 0 for minutes;
#    after setting -1 vanilla fire fully works: ageing observed, leaves
#    49->18 in ~35 s, adjacent TNT primed). This was the hidden reason
#    earlier fire fixtures looked "invalid" in scenarios 2/3.
#  - Selectors: combining x/y/z with distance= matches NOTHING from the
#    console in 26.4.1 (distance is measured from the executor, not from
#    the x/y/z point - verified empirically). Use tag= selectors; `data
#    get entity` additionally requires limit=1 (single-entity selector).
#  - Enderman carried block: NBT key is `carriedBlockState`, a BlockState
#    codec - the plain string form `carriedBlockState:"minecraft:stone"`
#    works; old `carriedBlock:{Name:...}` is silently ignored on load and
#    the map form uses key `id`, not `Name`. (All verified live.)
#  - Entities only tick in forceloaded/ticking chunks; merely command-
#    loaded chunks freeze mobs in place (observed: positions bit-exact
#    over minutes). Fixtures must sit inside the forceload area.
#
# Server console is fed through a named pipe, same harness as before:
#   NG_FIFO=/path/to/stdin.fifo ./scenario4.sh MOD
# Default path is kept for compatibility with the previous session.
#
# Runtime: ~8-10 minutes per mode (incl. the fire-ageing probe below).
# World must be fresh or cleaned between modes; fixtures below occupy
# x/z 400..500 / 400..440, y=99..104.
set -u
L=${1:-}
if [ -z "$L" ]; then echo "usage: NG_FIFO=... $0 MOD|VANILLA" >&2; exit 2; fi
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
[ -p "$F" ] || { echo "ERROR: $F is not a fifo - start the server with stdin from this fifo first (see docs/PLAN.md Phase 0)" >&2; exit 2; }
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
# count X1 X2 Y BLOCK Z1 Z2 LABEL  (position-by-position, NOT clone...filtered:
# clone returns the region VOLUME, which proved nothing in scenario.sh)
count(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.03
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5
}
say(){ c "say $1" 0.4; }

# ---------- clean slate + deterministic test environment ----------
c "kill @e[type=enderman]" 0.5; c "kill @e[type=creeper]" 0.5
c "kill @e[type=silverfish]" 0.5; c "kill @e[type=tnt]" 0.5
c "gamerule mob_griefing true" 0.5
c "gamerule random_tick_speed 3" 0.5
c "gamerule fire_spread_radius_around_player -1" 0.5
c "time set midnight" 0.5
c "time pause" 0.5
c "scoreboard objectives add cnt dummy" 0.5
c "forceload add 400 400 500 440" 3

# ---------- POSITIVE TICK CONTROL: fire ageing ----------
# Decompiled FireBlock.tick (MC 26.4.1, see precheck report): scheduled tick
# delay = 30+nextInt(10) ticks (1.5-2.0 s); age increment is +1 with
# probability 1/3 per tick (nextInt(3)/2). Expected time to age=15 is thus
# ~45 ticks ~= 79 s, NOT 30-60 s; at age=15 on stone the fire then burns out
# with p=1/4 per tick, so age=15 may only be observable for a few seconds.
# Positive control = ANY of AGE5/AGE10/AGE15 seen during a 150 s window with
# 2 s polling. Absence of all three in VANILLA = this run INVALID (no ticking).
# NOTE: precheck refuted the suspected FireBlockMixin ageing bug - ageing uses
# Level.setBlock(...,260), which the mixin redirect does not intercept; ageing
# must work in MOD mode too. If it does not, that is a real finding, record it.
# The probe fire sits on a single netherrack block (infiniburn support):
# tick() removes fire on non-burnable support once age>3 (a stone-
# support probe vanishes before AGE5 - observed), and fire on oak_planks
# burns through its own support (also observed). On netherrack the fire
# takes the infiniburn path: it ages to 15 and persists, the support is
# immune (flammability 0), and it cannot spread (neighbours stone/air).
c "fill 408 100 408 412 100 412 minecraft:stone" 0.8
c "setblock 410 100 410 minecraft:netherrack" 0.5
c "setblock 410 101 410 minecraft:fire" 0.5
say "PROBE_FIRE_PLACED"
for i in $(seq 1 60); do
  sleep 2
  c "execute if block 410 101 410 minecraft:fire[age=5] run say POSITIVE_FIRE_AGE5_SEEN" 0.15
  c "execute if block 410 101 410 minecraft:fire[age=10] run say POSITIVE_FIRE_AGE10_SEEN" 0.15
  c "execute if block 410 101 410 minecraft:fire[age=15] run say POSITIVE_FIRE_AGE15_SEEN" 0.15
done
c "execute if block 410 101 410 minecraft:fire run say PROBE_FIRE_STILL_PRESENT" 0.4

# ---------- CREEPER (normal) on dirt + damage-preservation probe ----------
# Platform: dirt y=100 on stone y=99, x420..432 z400..412. Iron golem victim
# 4 blocks away: record its Health BEFORE and AFTER - do not assume a numeric
# damage value a priori (explosion damage at this distance is modest).
c "fill 420 99 400 432 99 412 minecraft:stone" 0.8
c "fill 420 100 400 432 100 412 minecraft:dirt" 0.8
c "kill @e[type=iron_golem]" 0.4
c "summon iron_golem 430 101 406 {PersistenceRequired:1b,Tags:[\"nggolem\"]}" 0.6
c "data get entity @e[type=iron_golem,tag=nggolem,limit=1] Health" 0.8
say "GOLEM_HP_BEFORE_CREEPER_ABOVE"
count 420 432 100 minecraft:dirt 400 412 CREEPER_BEFORE
c "summon creeper 426 101 406 {ignited:1b,ExplosionRadius:3b,Fuse:0s}" 0.8
sleep 8
count 420 432 100 minecraft:dirt 400 412 CREEPER_AFTER
c "data get entity @e[type=iron_golem,tag=nggolem,limit=1] Health" 0.8
say "GOLEM_HP_AFTER_CREEPER_ABOVE"

# ---------- CHARGED CREEPER on dirt ----------
# VERIFY before trusting: NBT field name for charged creeper in 26.4.1
# (expected "powered:1b" - confirm in decompiled Creeper class, docs/PLAN.md Phase 1).
c "fill 440 99 400 452 99 412 minecraft:stone" 0.8
c "fill 440 100 400 452 100 412 minecraft:dirt" 0.8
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

# ENDERMAN TAKE (pit geometry - see header): grass ring at y=100 around a
# 5x5 pit (x442..446 z422..426) whose floor is stone y=99. Endermen stand IN
# the pit (feet Y~100), so TakeBlockGoal targets yt=100..102 and can hit the
# grass ring at y=100 within +-2 blocks. Roof y=104 blocks daylight teleport.
c "fill 440 99 420 448 99 428 minecraft:stone" 0.8
c "fill 440 100 420 448 100 428 minecraft:grass_block" 0.8
c "fill 442 100 422 446 100 426 minecraft:air" 0.8
c "fill 440 104 420 448 104 428 minecraft:stone" 0.8
count 440 448 100 minecraft:grass_block 420 428 ENDERGRASS_BEFORE
c "summon enderman 442 100 422 {PersistenceRequired:1b,Tags:[\"ngtk1\"]}" 0.4
c "summon enderman 444 100 423 {PersistenceRequired:1b,Tags:[\"ngtk1\"]}" 0.4
c "summon enderman 446 100 422 {PersistenceRequired:1b,Tags:[\"ngtk2\"]}" 0.4
c "summon enderman 443 100 424 {PersistenceRequired:1b,Tags:[\"ngtk2\"]}" 0.4
c "summon enderman 445 100 425 {PersistenceRequired:1b,Tags:[\"ngtk3\"]}" 0.4
c "summon enderman 442 100 426 {PersistenceRequired:1b,Tags:[\"ngtk3\"]}" 0.4
c "summon enderman 446 100 426 {PersistenceRequired:1b,Tags:[\"ngtk4\"]}" 0.4
c "summon enderman 444 100 424 {PersistenceRequired:1b,Tags:[\"ngtk4\"]}" 0.4

# ENDERMAN LEAVE: endermen already carrying a block over a big stone floor
# (x458..488 z418..436 y100), 8 carriers with teleport-resets to distinct
# spots. Leave-goal rolls 1/1000 per tick per carrier (bytecode-verified)
# and idle endermen teleport away, hence many carriers + resets + no void
# under the floor. Carried block is OBSIDIAN (summoned directly): the
# enderman_holdable tag excludes it, so the take-goal can never re-take a
# placed block and mask placements; the leave-goal path is identical for
# any carried block. Vanilla positive control = PLACEDOBS increases.
c "fill 458 100 418 488 100 436 minecraft:stone" 0.8
count 458 488 101 minecraft:obsidian 418 436 PLACEDOBS_BEFORE
c "summon enderman 462 101 422 {PersistenceRequired:1b,Tags:[\"nglv1\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4
c "summon enderman 464 101 424 {PersistenceRequired:1b,Tags:[\"nglv2\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4
c "summon enderman 466 101 426 {PersistenceRequired:1b,Tags:[\"nglv3\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4
c "summon enderman 463 101 427 {PersistenceRequired:1b,Tags:[\"nglv4\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4
c "summon enderman 470 101 430 {PersistenceRequired:1b,Tags:[\"nglv5\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4
c "summon enderman 474 101 423 {PersistenceRequired:1b,Tags:[\"nglv6\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4
c "summon enderman 478 101 431 {PersistenceRequired:1b,Tags:[\"nglv7\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4
c "summon enderman 482 101 426 {PersistenceRequired:1b,Tags:[\"nglv8\"],carriedBlockState:\"minecraft:obsidian\"}" 0.4

# SILVERFISH MERGE: 6 silverfish on a stone platform, x480..488 z400..408 y100
c "fill 480 99 400 488 99 408 minecraft:stone" 0.8
c "fill 480 100 400 488 100 408 minecraft:stone" 0.8
count 480 488 100 minecraft:infested_stone 400 408 INFESTED_BEFORE
c "summon silverfish 482 101 402 {PersistenceRequired:1b,Tags:[\"ngsf1\"]}" 0.3
c "summon silverfish 484 101 404 {PersistenceRequired:1b,Tags:[\"ngsf2\"]}" 0.3
c "summon silverfish 486 101 406 {PersistenceRequired:1b,Tags:[\"ngsf3\"]}" 0.3
c "summon silverfish 483 101 407 {PersistenceRequired:1b,Tags:[\"ngsf4\"]}" 0.3
c "summon silverfish 487 101 403 {PersistenceRequired:1b,Tags:[\"ngsf5\"]}" 0.3
c "summon silverfish 485 101 405 {PersistenceRequired:1b,Tags:[\"ngsf6\"]}" 0.3

# TNT + FIRE ADJACENT (variant A negative side): dirt x460..466 z400..406,
# TNT block at 463,101,403, fire at 462,101,403 on an oak_planks support
# block (burnable support keeps the fire on the valid tick path; on plain
# dirt/stone it self-extinguishes at age>3 - a stone-support fire next to
# TNT did prime it in micro-tests, but planks are the reliable trigger).
c "fill 460 99 400 466 99 406 minecraft:stone" 0.8
c "fill 460 100 400 466 100 406 minecraft:dirt" 0.8
c "setblock 462 100 403 minecraft:oak_planks" 0.5
c "setblock 463 101 403 minecraft:tnt" 0.5
c "setblock 462 101 403 minecraft:fire" 0.5
count 460 466 100 minecraft:dirt 400 406 TNTFIRE_DIRT_BEFORE

# TNT + REDSTONE (positive control, must work in BOTH modes): dirt x480..486 z420..426
c "fill 480 99 420 486 99 426 minecraft:stone" 0.8
c "fill 480 100 420 486 100 426 minecraft:dirt" 0.8
c "setblock 483 101 423 minecraft:tnt" 0.5
count 480 486 100 minecraft:dirt 420 426 TNTRED_DIRT_BEFORE
c "setblock 484 101 423 minecraft:redstone_block" 0.5

# 120 s parallel wait with periodic teleport-resets so endermen/silverfish
# stay on their fixtures instead of wandering away (previous failure mode).
# Resets go to DISTINCT tagged spots: teleporting every mob to one point would
# stack them into a single cell, and EndermanLeaveBlockGoal.canPlaceBlock
# requires the target cell to contain no entities.
for i in $(seq 1 24); do
  sleep 5
  c "tp @e[type=enderman,tag=ngtk1] 443 100 423" 0.15
  c "tp @e[type=enderman,tag=ngtk2] 445 100 423" 0.15
  c "tp @e[type=enderman,tag=ngtk3] 443 100 425" 0.15
  c "tp @e[type=enderman,tag=ngtk4] 445 100 425" 0.15
  c "tp @e[type=enderman,tag=nglv1] 462 101 422" 0.15
  c "tp @e[type=enderman,tag=nglv2] 464 101 424" 0.15
  c "tp @e[type=enderman,tag=nglv3] 466 101 426" 0.15
  c "tp @e[type=enderman,tag=nglv4] 463 101 427" 0.15
  c "tp @e[type=enderman,tag=nglv5] 470 101 430" 0.15
  c "tp @e[type=enderman,tag=nglv6] 474 101 423" 0.15
  c "tp @e[type=enderman,tag=nglv7] 478 101 431" 0.15
  c "tp @e[type=enderman,tag=nglv8] 482 101 426" 0.15
    c "tp @e[type=silverfish,tag=ngsf1] 482 101 402" 0.12
  c "tp @e[type=silverfish,tag=ngsf2] 484 101 404" 0.12
  c "tp @e[type=silverfish,tag=ngsf3] 486 101 406" 0.12
  c "tp @e[type=silverfish,tag=ngsf4] 483 101 407" 0.12
  c "tp @e[type=silverfish,tag=ngsf5] 487 101 403" 0.12
  c "tp @e[type=silverfish,tag=ngsf6] 485 101 405" 0.12
done

# ---------- after-counts ----------
count 420 426 100 minecraft:oak_leaves 420 426 LEAVES_AFTER120S
count 440 448 100 minecraft:grass_block 420 428 ENDERGRASS_AFTER120S
c "data get entity @e[type=enderman,tag=ngtk1,limit=1] carriedBlockState" 0.6
say "ENDERMAN_CARRIEDBLK_ABOVE"
count 458 488 101 minecraft:obsidian 418 436 PLACEDOBS_AFTER120S
count 480 488 100 minecraft:infested_stone 400 408 INFESTED_AFTER120S
c "execute if block 463 101 403 minecraft:tnt run say TNTFIRE_TNT_REMAINS" 0.5
c "execute if block 463 101 403 minecraft:air run say TNTFIRE_TNT_GONE" 0.5
count 460 466 100 minecraft:dirt 400 406 TNTFIRE_DIRT_AFTER120S
count 480 486 100 minecraft:dirt 420 426 TNTRED_DIRT_AFTER

# ---------- cleanup ----------
c "kill @e[type=enderman]" 0.4; c "kill @e[type=silverfish]" 0.4
c "kill @e[type=iron_golem]" 0.4
c "forceload remove 400 400 500 440" 0.5
say "SCENARIO4_${L}_DONE"
c "time resume" 0.3
