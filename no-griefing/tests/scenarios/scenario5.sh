#!/bin/bash
# scenario5.sh LABEL   (LABEL = MOD or VANILLA, printed into every marker)
#
# Second discriminating A/B scenario for no-griefing 1.0.2. It covers the
# mixins and the 1.0.2 fix that scenario4 does NOT exercise:
#   A. WITHER + WITHER ROSE  (WitherBossMixin, LivingEntityMixin fix in 1.0.2)
#        - a mob killed by a hostile killer: vanilla plants a WITHER_ROSE block,
#          1.0.2 must not plant the block AND must still drop the item
#        - the wither must not chew through a brick shell
#   B. END CRYSTAL ambient fire (EndCrystalMixin)
#        NOTE: vanilla only places this fire when serverLevel.getDragonFight()
#        != null (End dimension, or overworld after a dragon kill). In a fresh
#        overworld this section is INACTIVE by design: it logs whether the
#        crystal spawned and how many FIRE blocks exist; if VANILLA shows 0
#        fire, the section is INVALID, not PASS.
#   C. LAVA igniting a hollow oak "house" (LavaFluidMixin)
#   D. HOSTILE FIREBALL: a blaze shooting at a golem next to planks and TNT
#        (SmallFireballMixin + HostileProjectileBlockMixin)
#   E. P0#8 SILVERFISH WAKE-UP with an entity counter (SilverfishWakeUp*)
#
# SAME RULES AS scenario4 (all learned live on 31.12.2026, MC 26.4.1):
#   * Run VANILLA first on a FRESH world. Every POSITIVE CONTROL has to fire
#     in vanilla, otherwise the matching MOD result is INVALID, not PASS.
#   * gamerule ids are snake_case; there is no doFireTick / doDaylightCycle.
#     Night is frozen with `time set midnight` + `time pause`.
#   * `gamerule fire_spread_radius_around_player -1` is CRITICAL: with the
#     default 128 and no players online, fire never ticks at all.
#   * selectors with x/y/z + distance= match nothing from the console - use
#     tag= + limit=1. Entities only tick inside forceloaded chunks.
#   * Fixtures live in x 500..570, z 400..460, y 98..106 and do NOT overlap:
#       A  x500..522 z400..422 (wither arena, brick shell 504..518 z404..418)
#       A' x519..522 z404..422 (zombie + rose check spot)
#       B  x528..544 z400..416 (end crystal)
#       C  x546..566 z398..414 (lava house)
#       D  x500..518 z426..440 (blaze + golem + planks + TNT)
#       E  x520..526 z446..452 (silverfish + infested stones)
#
# Runtime: ~9-11 minutes per mode. Server stdin is fed through the same named
# pipe harness as scenario4:  NG_FIFO=/path/to/stdin.fifo ./scenario5.sh MOD
set -u
L=${1:-}
if [ -z "$L" ]; then echo "usage: NG_FIFO=... $0 MOD|VANILLA" >&2; exit 2; fi
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
[ -p "$F" ] || { echo "ERROR: $F is not a fifo - start the server with stdin from this fifo first (see docs/PLAN.md Phase 0)" >&2; exit 2; }
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
# count X1 X2 Y BLOCK Z1 Z2 LABEL  - position-by-position scoreboard counting
count(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.03
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5
}
say(){ c "say $1" 0.4; }
kill_tag(){ c "kill @e[type=$1,tag=$2]" 0.3; }
clean_tags(){
  kill_tag wither ngwither; kill_tag ender_dragon ngdragon
  kill_tag zombie ngzombie; kill_tag iron_golem nggolem
  kill_tag end_crystal ngcrystal
  kill_tag blaze ngblaze; kill_tag silverfish ngsf
}

# ---------- clean slate + deterministic test environment ----------
clean_tags
c "gamerule mob_griefing true" 0.5
c "gamerule random_tick_speed 3" 0.5
c "gamerule fire_spread_radius_around_player -1" 0.5
c "time set midnight" 0.5
c "time pause" 0.5
c "scoreboard objectives add cnt dummy" 0.5
c "forceload add 500 400 570 460" 3

# ---------- fixture self-check: the test volume must be empty ----------
# If any probe block is already there, the world is not fresh: stop rather
# than publish misleading numbers. (17 fixed probe points, all outside every
# fixture's build area.)
c "scoreboard players set total cnt 0" 0.3
for x in 500 522 527 545 567; do for z in 422 425 441 445 455; do
  c "execute if block $x 101 $z minecraft:stone run scoreboard players add total cnt 1" 0.05
done; done
c "say SCENARIO5_PREEXISTING_BLOCKS_ABOVE"
c "scoreboard players get total cnt" 0.5

# ==========================================================================
# SECTION A. WITHER + WITHER ROSE   (A: x500..522 z400..422, y99 floor)
# ==========================================================================
c "fill 500 99 400 522 99 422 minecraft:stone" 0.8
# Hollow 1-block-thick brick shell: outer 504..518 / 404..418, y100..103.
c "fill 504 100 404 518 103 418 minecraft:bricks" 0.9
c "fill 505 100 405 517 102 417 minecraft:air" 0.9
# 3x3 soul sand base at y100 + T arms at y101 in the middle of the shell.
c "fill 510 100 410 512 100 412 minecraft:soul_sand" 0.5
c "fill 510 101 411 512 101 411 minecraft:soul_sand" 0.5
c "setblock 511 101 411 minecraft:soul_sand" 0.5
# Killer: a wither. If /summon wither is rejected on this build the script
# says so explicitly and falls back to a NoAI dragon for the ROSE fixture
# only (createWitherRose runs for any hostile killer; only a WitherBoss would
# ever plant the rose block in vanilla).
c "summon wither 511 100 411 {PersistenceRequired:1b,Invulnerable:1b,Tags:[\"ngwither\"]}" 0.8
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_SUMMONED" 0.4
c "execute unless entity @e[type=wither,tag=ngwither] run say WITHER_SUMMON_FAILED" 0.4
c "execute unless entity @e[type=wither,tag=ngwither] run summon ender_dragon 511 100 411 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngdragon\"]}" 0.6
c "execute if entity @e[type=ender_dragon,tag=ngdragon] run say DRAGON_KILLER_PRESENT" 0.4
# 3 NoAI zombies on a DIRT patch outside the shell (x520): a wither rose can
# only survive on soil, so vanilla can actually plant its block here - that
# is the positive control. On stone vanilla would fall back to the item drop
# and the A/B would be blind.
c "fill 520 99 407 520 99 415 minecraft:dirt" 0.6
c "summon zombie 520 100 408 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "summon zombie 520 100 411 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "summon zombie 520 100 414 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "execute if entity @e[type=wither,tag=ngwither] run damage @e[type=zombie,tag=ngzombie] 100 minecraft:wither by @e[type=wither,tag=ngwither,limit=1]" 0.8
c "execute unless entity @e[type=wither,tag=ngwither] run damage @e[type=zombie,tag=ngzombie] 100 minecraft:wither by @e[type=ender_dragon,tag=ngdragon,limit=1]" 0.8
say "WITHER_ROSE_ZOMBIES_KILLED"
# Give the death processing a moment, then check the rose BEFORE touching the
# wither (its spawn blast may have moved nothing in this area yet).
sleep 5
# ROSE BLOCK: vanilla plants one at each zombie death spot (y100, x520);
# 1.0.2 must place nothing. Count rose blocks over x519..521 z407..415 y100.
c "scoreboard players set total cnt 0" 0.3
for x in 519 520 521; do for z in $(seq 407 415); do
  c "execute if block $x 100 $z minecraft:wither_rose run scoreboard players add total cnt 1" 0.04
done; done
c "say COUNT_${L}_ROSEBLOCK_AT_ZOMBIES"
c "scoreboard players get total cnt" 0.5
# ROSE ITEM: same world is fresh, so any item entity is a rose from the drop.
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=item] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_ITEM_ENTITIES"
c "scoreboard players get total cnt" 0.5
c "execute if entity @e[type=item,nbt={Item:{id:\"minecraft:wither_rose\"}}] run say ROSE_ITEM_FOUND_ANYWHERE" 0.5
# Wither shell: vanilla only chews blocks while destroyBlocksTick is running,
# and that timer is (re)armed when the wither is HURT. Wait out the spawn
# invulnerability (~11 s), hurt it, then compare the brick shell before/after.
sleep 20
c "execute if entity @e[type=wither,tag=ngwither] run damage @e[type=wither,tag=ngwither] 1 minecraft:generic" 0.8
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_HURT_FOR_DESTROY_TICK" 0.4
count 504 518 100 minecraft:bricks 404 418 WITHER_BRICKS_Y100_BEFORE
sleep 60
count 504 518 100 minecraft:bricks 404 418 WITHER_BRICKS_Y100_AFTER
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_STILL_ALIVE" 0.4

# ==========================================================================
# SECTION B. END CRYSTAL ambient fire   (x528..544 z400..416)
# ==========================================================================
c "fill 528 99 400 544 99 416 minecraft:stone" 0.8
c "fill 528 100 400 544 100 416 minecraft:stone" 0.8
c "summon end_crystal 536 101 408 {Tags:[\"ngcrystal\"]}" 0.6
c "execute if entity @e[type=end_crystal,tag=ngcrystal] run say ENDCRYSTAL_SPAWNED" 0.4
sleep 15
c "execute if entity @e[type=end_crystal,tag=ngcrystal] run say ENDCRYSTAL_STILL_ALIVE" 0.4
c "scoreboard players set total cnt 0" 0.3
for x in $(seq 530 542); do for z in $(seq 402 414); do
  c "execute if block $x 101 $z minecraft:fire run scoreboard players add total cnt 1" 0.03
  c "execute if block $x 102 $z minecraft:fire run scoreboard players add total cnt 1" 0.03
done; done
c "say COUNT_${L}_CRYSTAL_FIRE_BLOCKS"
c "scoreboard players get total cnt" 0.5

# ==========================================================================
# SECTION C. LAVA igniting a hollow oak "house"   (x546..566 z398..414)
# ==========================================================================
c "fill 546 99 398 566 99 414 minecraft:stone" 0.8
# walls (perimeter) y100..y101 + roof y102, hollow inside (549..563,401..411)
c "fill 548 100 400 564 100 412 minecraft:oak_planks" 0.8
c "fill 548 101 400 564 101 412 minecraft:oak_planks" 0.8
c "fill 548 102 400 564 102 412 minecraft:oak_planks" 0.8
c "fill 549 100 401 563 101 411 minecraft:air" 0.9
c "setblock 556 100 406 minecraft:lava" 0.6
say "LAVA_HOUSE_PLACED"
sleep 90
c "scoreboard players set total cnt 0" 0.3
for x in $(seq 549 563); do for z in $(seq 401 411); do
  c "execute if block $x 100 $z minecraft:fire run scoreboard players add total cnt 1" 0.02
  c "execute if block $x 101 $z minecraft:fire run scoreboard players add total cnt 1" 0.02
  c "execute if block $x 102 $z minecraft:fire run scoreboard players add total cnt 1" 0.02
done; done
c "say COUNT_${L}_LAVA_HOUSE_FIRE_BLOCKS"
c "scoreboard players get total cnt" 0.5
count 548 564 100 minecraft:oak_planks 400 412 LAVA_HOUSE_PLANKS_Y100_AFTER

# ==========================================================================
# SECTION D. HOSTILE FIREBALL: blaze -> golem, planks + TNT on the floor
#            (x500..518 z426..440)
# ==========================================================================
c "fill 500 99 426 518 99 440 minecraft:stone" 0.8
c "fill 502 100 428 516 100 428 minecraft:oak_planks" 0.8
c "setblock 506 100 432 minecraft:tnt" 0.5
c "setblock 506 100 438 minecraft:tnt" 0.5
# NoAI iron golem = a valid target that does not fight back.
c "summon iron_golem 514 100 436 {PersistenceRequired:1b,NoAI:1b,Tags:[\"nggolem\"]}" 0.5
c "summon blaze 503 100 436 {PersistenceRequired:1b,Tags:[\"ngblaze\"]}" 0.6
c "execute if entity @e[type=blaze,tag=ngblaze] run say BLAZE_SPAWNED" 0.4
c "execute if entity @e[type=iron_golem,tag=nggolem] run say GOLEM_TARGET_SPAWNED" 0.4
sleep 60
c "scoreboard players set total cnt 0" 0.3
for x in $(seq 500 518); do for z in $(seq 427 440); do
  c "execute if block $x 100 $z minecraft:fire run scoreboard players add total cnt 1" 0.02
  c "execute if block $x 101 $z minecraft:fire run scoreboard players add total cnt 1" 0.02
done; done
c "say COUNT_${L}_FIREBALL_FIRE_BLOCKS"
c "scoreboard players get total cnt" 0.5
c "execute if block 506 100 432 minecraft:tnt run say FIREBALL_TNT_1_REMAINS" 0.4
c "execute if block 506 100 438 minecraft:tnt run say FIREBALL_TNT_2_REMAINS" 0.4

# ==========================================================================
# SECTION E. P0#8 SILVERFISH WAKE-UP with entity counter (x520..526 z446..452)
# ==========================================================================
# Stone cube at y100 with 3 infested_stone buried inside, 1-block air gap
# y101 and a stone roof y102 so the silverfish stay in the gap. The vanilla
# WakeUpFriendsGoal decrements its timer when HURT (no player here), so this
# section needs either an external hit or luck - read it together with
# INFESTED_* and SILVERFISH_ENTITIES_*: if VANILLA shows 0 change, the
# section is INVALID rather than PASS.
c "fill 520 100 446 526 100 452 minecraft:stone" 0.8
c "fill 520 102 446 526 102 452 minecraft:stone" 0.8
c "setblock 522 100 448 minecraft:infested_stone" 0.5
c "setblock 524 100 450 minecraft:infested_stone" 0.5
c "setblock 523 100 450 minecraft:infested_stone" 0.5
count 520 526 100 minecraft:infested_stone 446 452 INFESTED_BEFORE
for i in 1 2 3 4 5 6; do
  c "summon silverfish 523 101 448 {PersistenceRequired:1b,Tags:[\"ngsf\"]}" 0.3
done
c "execute if entity @e[type=silverfish,tag=ngsf] run say SILVERFISH_SPAWNED" 0.4
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=silverfish] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_SILVERFISH_ENTITIES_BEFORE"
c "scoreboard players get total cnt" 0.5
# Wake the goal up: hurt them with a hostile-caused hit so their timer is
# reset while the timer itself decrements naturally (vanilla: breaks infested).
c "damage @e[type=silverfish] 1 minecraft:mob_attack" 0.5
c "damage @e[type=silverfish] 1 minecraft:mob_attack" 0.5
sleep 100
count 520 526 100 minecraft:infested_stone 446 452 INFESTED_AFTER
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=silverfish] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_SILVERFISH_ENTITIES_AFTER"
c "scoreboard players get total cnt" 0.5

# ---------- cleanup ----------
clean_tags
c "gamerule fire_spread_radius_around_player 128" 0.5
c "forceload remove 500 400 570 460" 0.5
say "SCENARIO5_${L}_DONE"
c "time resume" 0.3
