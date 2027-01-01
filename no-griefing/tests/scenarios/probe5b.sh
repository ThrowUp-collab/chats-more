#!/bin/bash
# Probe: can a HOSTILE-owned projectile be scripted deterministically?
# (owner UUID taken from the server chat, so no player is needed)
set -u
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
LOG=${LOG:-/home/user/mcserver/probe-vanilla.log}
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
say(){ c "say $1" 0.4; }
pcount(){ c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.02
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${LAB:-P}_$7" 0.4; }

c "forceload add 540 420 600 470" 3
c "fill 550 99 425 575 99 445 minecraft:stone" 0.8
c "fill 550 100 425 575 100 445 minecraft:dirt" 0.8
c "fill 550 101 425 575 104 445 minecraft:air" 0.9

# ---------- P4: TNT hit by a hostile-owned small fireball ----------
say "P4_START"
c "summon zombie 553 101 427 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ppz\"]}" 0.6
c "data get entity @e[type=zombie,tag=ppz,limit=1] UUID" 1.2
say "P4_UUID_LINE_ABOVE"
pcount 550 575 100 minecraft:dirt 425 445 P4_DIRT_BEFORE
c "setblock 560 100 430 minecraft:tnt" 0.5
c "execute if block 560 100 430 minecraft:tnt run say P4_TNT_PLACED" 0.4
set +u
OWNER=$(grep -o "entity data: \[I;[^]]*\]" "$LOG" | tail -1 | sed 's/entity data: //')
set -u
echo "OWNER=$OWNER" >&2
c "summon minecraft:small_fireball 560 100 426 {Owner:$OWNER,Motion:[0.0,0.0,0.6]}" 0.8
say "P4_FIREBALL_LAUNCHED"
sleep 6
c "execute if block 560 100 430 minecraft:tnt run say P4_TNT_INTACT" 0.4
c "execute unless block 560 100 430 minecraft:tnt run say P4_TNT_GONE" 0.4
c "execute if entity @e[type=small_fireball] run say P4_FIREBALL_STILL_FLYING" 0.4
pcount 550 575 100 minecraft:dirt 425 445 P4_DIRT_AFTER

# ---------- P5: hostile fireball sets fire on planks ----------
say "P5_START"
c "fill 566 100 430 568 102 432 minecraft:oak_planks" 0.8
pcount 560 575 100 minecraft:fire 425 445 P5_FIRE_BEFORE
c "summon minecraft:small_fireball 566 100 426 {Owner:$OWNER,Motion:[0.0,0.0,0.6]}" 0.8
say "P5_FIREBALL_LAUNCHED"
for i in $(seq 1 8); do
  sleep 2
  c "execute if block 566 100 429 minecraft:fire run say P5_FIRE_AT_429" 0.15
  c "execute if block 566 100 430 minecraft:fire run say P5_FIRE_AT_430" 0.15
  c "execute if entity @e[type=small_fireball] run say P5_FIREBALL_STILL_FLYING" 0.15
done
pcount 560 575 101 minecraft:fire 425 445 P5_FIRE_Y101_AFTER
pcount 560 575 100 minecraft:fire 425 445 P5_FIRE_Y100_AFTER
say "PROBE_B_DONE"
