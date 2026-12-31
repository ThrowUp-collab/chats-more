#!/bin/bash
# DEPRECATED - DO NOT USE for verification (30.12.2026 finding):
# this script counts blocks with `clone ... filtered`, which returns the
# VOLUME of the region, not the number of matching blocks - its before/after
# numbers (e.g. "81 -> 81") are meaningless. Superseded by scenario2.sh
# (position-by-position scoreboard counting, creeper/TNT only) and
# scenario4.sh (discriminating fire/enderman/silverfish fixtures).
# Kept only as a historical record of the first attempt.
#
# usage: scenario.sh  (writes console commands into server stdin fifo)
F=/home/user/mcserver/stdin.fifo
c(){ echo "$1" > $F; sleep "${2:-1}"; }
c "forceload add 90 90 150 150" 3
c "fill 100 99 100 112 99 112 minecraft:stone" 1
c "fill 100 100 100 112 104 112 minecraft:air" 1
c "fill 100 100 100 112 100 112 minecraft:stone" 1
c "fill 100 101 100 112 103 112 minecraft:stone" 1
c "summon creeper 106 101 106 {ignited:1b,ExplosionRadius:3b,Fuse:0s}" 1
c "clone 100 100 100 112 103 112 100 60 100 filtered minecraft:stone normal" 1
sleep 10
echo "E1_CREEPER_STONE_AFTER:"; c "clone 100 100 100 112 103 112 100 60 100 filtered minecraft:stone normal" 3
c "fill 120 99 100 132 99 112 minecraft:stone" 1
c "fill 120 100 100 132 104 112 minecraft:air" 1
c "fill 120 100 100 132 100 112 minecraft:stone" 1
c "fill 120 101 100 132 103 112 minecraft:stone" 1
c "summon tnt 126 101 106 {fuse:10}" 1
sleep 12
c "clone 120 100 100 132 103 112 120 60 100 filtered minecraft:stone normal" 3
c "fill 140 99 140 146 99 146 minecraft:air" 1
c "fill 140 100 140 146 100 146 minecraft:oak_planks" 1
c "fill 140 101 140 146 101 146 minecraft:air" 1
c "setblock 143 101 143 minecraft:fire" 1
c "clone 140 100 140 146 100 146 140 60 140 filtered minecraft:oak_planks normal" 2
c "fill 116 100 116 124 100 124 minecraft:grass_block" 1
c "summon enderman 120 101 120 {carriedBlock:{Name:\"minecraft:stone\"}}" 1
c "clone 116 100 116 124 100 124 116 60 116 filtered minecraft:grass_block normal" 2
echo "WAIT_60S"
sleep 60
c "clone 116 100 116 124 100 124 116 60 116 filtered minecraft:grass_block normal" 2
c "clone 140 100 140 146 100 146 140 60 140 filtered minecraft:oak_planks normal" 2
c "data get entity @e[type=enderman,limit=1] carriedBlock" 2
c "list" 2
echo "SCENARIO_DONE"
