#!/bin/bash
# usage: NG_FIFO=/path/to/stdin.fifo scenario3.sh LABEL
#
# KNOWN INVALID FIXTURES (run 30.12.2026, see docs/PLAN.md Phase 2): side-fire
# on oak planks and a single daylight enderman triggered NOTHING in vanilla
# either (49->49 at 100 s, 81->81 at 120 s) - these results prove nothing
# about the mod. Use scenario4.sh for the discriminating re-run.
L=${1:-}
[ -n "$L" ] || { echo "usage: NG_FIFO=... $0 MOD|VANILLA" >&2; exit 2; }
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
c(){ echo "$1" > $F; sleep "${2:-0.3}"; }
count(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.05
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5
}
c "forceload add 290 190 340 240" 3
# SIDE FIRE: planks 300..306 x100 x300..306; fire in AIR at 307,100,303 (adjacent to planks x=306)
c "fill 300 99 300 308 99 306 minecraft:stone" 1
c "fill 300 100 300 308 104 306 minecraft:air" 1
c "fill 300 100 300 306 100 306 minecraft:oak_planks" 1
c "setblock 307 100 303 minecraft:fire" 1
count 300 306 100 minecraft:oak_planks 300 306 SIDEFIRE_BEFORE
sleep 40
count 300 306 100 minecraft:oak_planks 300 306 SIDEFIRE_AFTER40S
sleep 60
count 300 306 100 minecraft:oak_planks 300 306 SIDEFIRE_AFTER100S
# ENDERMAN: grass 320..328 x100 x320..328 ; enderman stands at 324,101,324
c "fill 320 99 320 328 99 328 minecraft:stone" 1
c "fill 320 100 320 328 104 328 minecraft:air" 1
c "fill 320 100 320 328 100 328 minecraft:grass_block" 1
count 320 328 100 minecraft:grass_block 320 328 ENDER_BEFORE
c "summon enderman 324 101 324" 1
sleep 120
count 320 328 100 minecraft:grass_block 320 328 ENDER_AFTER120S
c "say SCENARIO3_${L}_DONE" 1
