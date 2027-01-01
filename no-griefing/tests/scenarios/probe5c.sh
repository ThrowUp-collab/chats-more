#!/bin/bash
# Probe C: hostile-owned fireball launched in AIR at a TNT block / plank tower.
set -u
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
LOG=${LOG:-/home/user/mcserver/probe-vanilla.log}
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
say(){ c "say $1" 0.4; }
pcount(){ c "scoreboard players set total cnt 0" 0.2
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.02
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${LAB:-P}_$7" 0.4; }

c "forceload add 580 420 620 470" 3
c "fill 580 99 440 610 99 465 minecraft:stone" 0.8
c "fill 580 100 440 610 100 465 minecraft:dirt" 0.8
c "fill 580 101 440 610 104 465 minecraft:air" 0.9
c "summon zombie 583 101 442 {PersistenceRequired:1b,NoAI:1b,Tags:[\"cqz\"]}" 0.6
c "data get entity @e[type=zombie,tag=cqz,limit=1] UUID" 1.2
sleep 1
OWNER=$(grep -o "entity data: \[I;[^]]*\]" "$LOG" | tail -1 | sed 's/entity data: //')
echo "OWNER=$OWNER" >&2

say "P6_START"
pcount 580 610 100 minecraft:dirt 440 465 P6_DIRT_BEFORE
c "setblock 600 101 455 minecraft:tnt" 0.5
c "execute if block 600 101 455 minecraft:tnt run say P6_TNT_PLACED" 0.4
c "summon minecraft:small_fireball 600 101 450 {Owner:$OWNER,Motion:[0.0,0.0,0.6]}" 0.8
say "P6_FIREBALL_LAUNCHED"
for i in $(seq 1 8); do
  sleep 1
  c "execute unless block 600 101 455 minecraft:tnt run say P6_TNT_GONE" 0.15
  c "execute if entity @e[type=small_fireball] run say P6_FIREBALL_FLYING" 0.15
done
pcount 580 610 100 minecraft:dirt 440 465 P6_DIRT_AFTER

say "P7_START"
c "fill 604 101 450 604 103 452 minecraft:oak_planks" 0.6
c "summon minecraft:small_fireball 600 101 451 {Owner:$OWNER,Motion:[0.6,0.0,0.0]}" 0.8
say "P7_FIREBALL_LAUNCHED"
for i in $(seq 1 8); do
  sleep 1
  c "execute if block 604 101 451 minecraft:fire run say P7_FIRE_604_101_451" 0.15
  c "execute if block 603 101 451 minecraft:fire run say P7_FIRE_603_101_451" 0.15
done
pcount 580 610 100 minecraft:fire 440 465 P7_FIRE_Y100
pcount 580 610 101 minecraft:fire 440 465 P7_FIRE_Y101
say "PROBE_C_DONE"
