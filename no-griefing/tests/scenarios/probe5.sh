#!/bin/bash
# Diagnostic probes for scenario5 sections A (rose), C (lava), D (fireball).
# Run on a VANILLA server: controls must fire without the mod.
set -u
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
[ -p "$F" ] || { echo "ERROR: $F is not a fifo" >&2; exit 2; }
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
say(){ c "say $1" 0.4; }
pcount(){ # pcount X1 X2 Y BLOCK Z1 Z2 LABEL
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.02
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${LAB:-P}_$7" 0.4
}

c "gamerule mob_griefing true" 0.4
c "gamerule random_tick_speed 3" 0.4
c "gamerule fire_spread_radius_around_player -1" 0.4
c "time set midnight" 0.3; c "time pause" 0.3
c "scoreboard objectives add cnt dummy" 0.4
c "forceload add 480 380 590 470" 3

# ---------- P1: wither rose, one zombie at a time ----------
say "P1_START"
c "fill 480 99 400 500 99 420 minecraft:stone" 0.8
c "fill 480 100 400 500 100 420 minecraft:air" 0.8
c "fill 485 99 405 485 99 415 minecraft:dirt" 0.6
c "summon wither 485 120 410 {PersistenceRequired:1b,NoAI:1b,Tags:[\"pw\"]}" 0.8
c "summon zombie 485 100 406 {PersistenceRequired:1b,NoAI:1b,Tags:[\"pz1\"]}" 0.4
c "summon zombie 485 100 410 {PersistenceRequired:1b,NoAI:1b,Tags:[\"pz2\"]}" 0.4
c "summon zombie 485 100 414 {PersistenceRequired:1b,NoAI:1b,Tags:[\"pz3\"]}" 0.4
say "P1_ZOMBIES_SUMMONED"
# one entity at a time, kill credit to the (NoAI, 30 blocks above) wither
c "execute as @e[type=zombie,tag=pz1,limit=1] run damage @s 100 minecraft:wither by @e[type=wither,tag=pw,limit=1]" 1.0
c "execute as @e[type=zombie,tag=pz2,limit=1] run damage @s 100 minecraft:wither by @e[type=wither,tag=pw,limit=1]" 1.0
c "execute as @e[type=zombie,tag=pz3,limit=1] run damage @s 100 minecraft:wither by @e[type=wither,tag=pw,limit=1]" 1.0
sleep 3
c "execute if entity @e[type=zombie,tag=pz1] run say P1_Z1_STILL_ALIVE" 0.4
pcount 484 486 100 minecraft:wither_rose 404 416 P1_ROSE_BLOCK
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=item] run scoreboard players add total cnt 1" 0.4
c "scoreboard players get total cnt" 0.5
say "COUNT_${LAB:-P}_P1_ITEM_ENTITIES"
c "execute as @e[type=item] run data get entity @s Item.id" 0.6

# ---------- P2: lava against a plank wall, polled ----------
say "P2_START"
c "fill 520 99 400 540 99 420 minecraft:stone" 0.8
c "fill 522 100 402 538 100 418 minecraft:oak_planks" 0.8
c "fill 522 101 402 538 101 418 minecraft:oak_planks" 0.8
c "fill 522 102 402 538 102 418 minecraft:oak_planks" 0.8
c "fill 523 100 403 537 101 417 minecraft:air" 0.9
pcount 522 538 100 minecraft:oak_planks 402 418 P2_PLANKS_BEFORE
c "setblock 523 100 408 minecraft:lava" 0.6
c "setblock 523 100 412 minecraft:lava" 0.6
say "P2_LAVA_PLACED"
for i in $(seq 1 20); do
  sleep 2
  c "execute if block 523 100 408 minecraft:fire run say P2_FIRE_AT_LAVA_POS" 0.15
  c "execute if block 524 100 408 minecraft:fire run say P2_FIRE_INSIDE" 0.15
  c "execute if block 523 101 408 minecraft:fire run say P2_FIRE_ABOVE" 0.15
done
pcount 522 538 100 minecraft:oak_planks 402 418 P2_PLANKS_AFTER
pcount 520 540 100 minecraft:fire 400 420 P2_FIRE_ANYWHERE_100
pcount 520 540 101 minecraft:fire 400 420 P2_FIRE_ANYWHERE_101

# ---------- P3: blaze provoked by an iron golem ----------
say "P3_START"
c "fill 545 99 400 565 99 420 minecraft:stone" 0.8
c "fill 545 100 400 565 104 420 minecraft:air" 0.9
c "setblock 550 100 405 minecraft:oak_planks" 0.4
c "setblock 551 100 405 minecraft:oak_planks" 0.4
c "setblock 550 101 405 minecraft:oak_planks" 0.4
c "summon iron_golem 557 100 410 {PersistenceRequired:1b,Tags:[\"pg\"]}" 0.8
c "summon blaze 550 100 410 {PersistenceRequired:1b,Tags:[\"pb\"]}" 0.8
c "execute if entity @e[type=blaze,tag=pb] run say P3_BLAZE_SUMMONED" 0.4
c "damage @e[type=blaze,tag=pb,limit=1] 1 minecraft:generic by @e[type=iron_golem,tag=pg,limit=1]" 1.0
say "P3_BLAZE_HIT"
for i in $(seq 1 15); do
  sleep 2
  c "execute if entity @e[type=small_fireball] run say P3_FIREBALL_IN_FLIGHT" 0.15
  c "execute if block 550 100 405 minecraft:fire run say P3_FIRE_ON_PLANKS_550" 0.15
  c "execute if block 551 100 405 minecraft:fire run say P3_FIRE_ON_PLANKS_551" 0.15
done
pcount 545 565 100 minecraft:fire 400 420 P3_FIRE_Y100
pcount 545 565 101 minecraft:fire 400 420 P3_FIRE_Y101
c "execute if entity @e[type=blaze,tag=pb] run say P3_BLAZE_ALIVE" 0.4
c "execute if entity @e[type=iron_golem,tag=pg] run say P3_GOLEM_ALIVE" 0.4
say "PROBE_DONE"
