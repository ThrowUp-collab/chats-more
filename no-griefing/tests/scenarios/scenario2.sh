#!/bin/bash
# usage: NG_FIFO=/path/to/stdin.fifo scenario2.sh LABEL
# writes console commands into the server stdin fifo (path via NG_FIFO,
# default kept from the 30.12.2026 session for compatibility)
#
# KNOWN INVALID FIXTURES (run 30.12.2026, see docs/PLAN.md Phase 2):
# FIRE (oak planks) and ENDERMAN (single mob, daylight, 60 s) triggered
# NOTHING in vanilla either (49->49 and 81->81) - those two results prove
# nothing about the mod. Only CREEPER (169->169 vs vanilla 169->168, weak
# stone fixture) and TNT (equal in both modes, by design) were indicative.
# Use scenario4.sh for the discriminating re-run.
L=${1:-}
[ -n "$L" ] || { echo "usage: NG_FIFO=... $0 MOD|VANILLA" >&2; exit 2; }
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
c(){ echo "$1" > $F; sleep "${2:-0.3}"; }
# count X1 X2 Y BLOCK Z1 Z2 LABEL
count(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.05
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5
}
c "scoreboard objectives add cnt dummy" 1
c "forceload add 190 190 290 290" 3
# CREEPER: stone slab 200..212 x 101 x 200..212, creeper at 206,101,206 radius 3
c "fill 200 99 200 212 99 212 minecraft:stone" 1
c "fill 200 100 200 212 104 212 minecraft:air" 1
c "fill 200 100 200 212 100 212 minecraft:stone" 1
c "fill 200 101 200 212 101 212 minecraft:stone" 1
count 200 212 101 minecraft:stone 200 212 CREEPER_BEFORE
c "summon creeper 206 102 206 {ignited:1b,ExplosionRadius:3b,Fuse:0s}" 1
sleep 8
count 200 212 101 minecraft:stone 200 212 CREEPER_AFTER
# TNT: stone 220..232 x 101 x 200..212, TNT at 226,102,206
c "fill 220 99 200 232 99 212 minecraft:stone" 1
c "fill 220 100 200 232 104 212 minecraft:air" 1
c "fill 220 101 200 232 101 212 minecraft:stone" 1
count 220 232 101 minecraft:stone 200 212 TNT_BEFORE
c "summon tnt 226 102 206 {fuse:10}" 1
sleep 14
count 220 232 101 minecraft:stone 200 212 TNT_AFTER
# FIRE: oak planks 240..246 x 100 x 240..246, fire at 243,101,243
c "fill 240 99 240 246 99 246 minecraft:stone" 1
c "fill 240 100 240 246 104 246 minecraft:air" 1
c "fill 240 100 240 246 100 246 minecraft:oak_planks" 1
c "setblock 243 101 243 minecraft:fire" 1
count 240 246 100 minecraft:oak_planks 240 246 FIRE_BEFORE
sleep 60
count 240 246 100 minecraft:oak_planks 240 246 FIRE_AFTER60S
# GRASS + ENDERMAN: grass 260..268 x 100 x 260..268 ; enderman at 264,101,264
c "fill 260 99 260 268 99 268 minecraft:stone" 1
c "fill 260 100 260 268 104 268 minecraft:air" 1
c "fill 260 100 260 268 100 268 minecraft:grass_block" 1
count 260 268 100 minecraft:grass_block 260 268 ENDER_BEFORE
c "summon enderman 264 101 264" 1
sleep 60
count 260 268 100 minecraft:grass_block 260 268 ENDER_AFTER60S
c "say SCENARIO2_${L}_DONE" 1
