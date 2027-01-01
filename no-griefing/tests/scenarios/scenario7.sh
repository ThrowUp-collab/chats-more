#!/bin/bash
# scenario7.sh LABEL   (LABEL = MOD or VANILLA)
#
# 1) ОГОНЬ: что именно делает мод — огонь совсем не перекидывается или
#    «заползает» на листву и живёт там? (вопрос владельца мода)
#      I1 огонь на досках рядом с листвой: следим 100 с за (а) самим огнём,
#         (б) его возрастом, (в) листвой, (г) досками, (д) огнём в округе.
# 2) ДРАКОН: ванильный дракон ломает всё, чего нет в теге minecraft:dragon_immune
#    (там только обсидиан, камень Края, железные прутья, барьеры и т.п.).
#    Проверяем: дракон, заспавненный ВНУТРИ дощатой коробки, разносит доски
#    (ваниль) или нет (мод); камень Края не должен страдать ни там, ни там.
# 3) ГРЯДКА: падение существа на farmland. В 1.0.3 вытаптывание запрещено
#    полностью (и мобам, и игроку), естественное высыхание без воды — осталось.
#
#   NG_FIFO=/path/to/stdin.fifo ./scenario7.sh MOD|VANILLA
# Runtime: ~4 минуты на режим.
set -u
L=${1:-}
if [ -z "$L" ]; then echo "usage: NG_FIFO=... $0 MOD|VANILLA" >&2; exit 2; fi
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
[ -p "$F" ] || { echo "ERROR: $F is not a fifo" >&2; exit 2; }
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
VANILLA=0; [ "$L" = "VANILLA" ] && VANILLA=1
say(){ c "say $1" 0.4; }
count(){ c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.012
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5; }
count_end(){ c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for y in $(seq $3 $4); do for z in $(seq $5 $6); do
    c "execute in minecraft:the_end if block $x $y $z $7 run scoreboard players add total cnt 1" 0.012
  done; done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$8" 0.5; }

c "kill @e[type=zombie]" 0.3
c "gamerule mob_griefing true" 0.4
c "gamerule random_tick_speed 3" 0.4
c "gamerule fire_spread_radius_around_player -1" 0.4
c "gamerule do_mob_loot false" 0.3
c "time set midnight" 0.3; c "time pause" 0.3
c "scoreboard objectives add cnt dummy" 0.5
c "forceload add 596 396 640 430" 3

# ============================ I. ОГОНЬ =====================================
c "fill 598 99 398 618 99 418 minecraft:stone" 0.8
c "fill 598 100 398 618 100 418 minecraft:oak_planks" 0.8
c "fill 598 101 398 618 101 418 minecraft:air" 0.6
# стена листвы в 2 блоках от места поджога
c "fill 604 101 400 604 101 416 minecraft:oak_leaves[persistent=true]" 0.6
count 600 618 100 minecraft:oak_planks 398 418 I_PLANKS_BEFORE
count 602 606 101 minecraft:oak_leaves 398 418 I_LEAVES_BEFORE
c "setblock 602 101 408 minecraft:fire" 0.5
c "execute if block 602 101 408 minecraft:fire run say I_FIRE_PLACED" 0.4
for i in $(seq 1 20); do
  sleep 5
  c "execute if block 602 101 408 minecraft:fire run say I_FIRE_ALIVE" 0.12
  c "execute unless block 602 101 408 minecraft:fire run say I_FIRE_OUT" 0.12
  c "execute if block 602 101 408 minecraft:fire[age=15] run say I_FIRE_AGE15" 0.12
  c "execute if block 603 101 408 minecraft:fire run say I_FIRE_CREPT_1" 0.12
  c "execute if block 604 101 408 minecraft:fire run say I_FIRE_ON_LEAVES" 0.12
done
count 600 618 100 minecraft:oak_planks 398 418 I_PLANKS_AFTER
count 602 606 101 minecraft:oak_leaves 398 418 I_LEAVES_AFTER
count 598 618 101 minecraft:fire 398 418 I_FIRE_COUNT_Y101
count 598 618 100 minecraft:fire 398 418 I_FIRE_COUNT_Y100

# ============================ J. ДРАКОН ====================================
c "execute in minecraft:the_end run forceload add 180 180 240 240" 2
# коробка из досок 9x5x9 с каменной прослойкой из камня Края
c "execute in minecraft:the_end run fill 205 100 205 213 104 213 minecraft:oak_planks" 0.9
c "execute in minecraft:the_end run fill 206 101 206 212 103 212 minecraft:air" 0.9
c "execute in minecraft:the_end run fill 205 100 205 205 104 213 minecraft:end_stone" 0.7
count_end 204 214 100 105 204 214 minecraft:oak_planks J_PLANKS_BEFORE
count_end 204 214 100 105 204 214 minecraft:end_stone J_ENDSTONE_BEFORE
c "execute in minecraft:the_end run summon minecraft:ender_dragon 209 102 209" 1.2
c "execute in minecraft:the_end if entity @e[type=ender_dragon] run say J_DRAGON_SUMMONED" 0.5
c "execute in minecraft:the_end unless entity @e[type=ender_dragon] run say INVALID_${L}_J_NO_DRAGON" 0.5
sleep 12
count_end 204 214 100 105 204 214 minecraft:oak_planks J_PLANKS_AFTER
count_end 204 214 100 105 204 214 minecraft:end_stone J_ENDSTONE_AFTER
c "execute in minecraft:the_end if entity @e[type=ender_dragon] run say J_DRAGON_STILL_ALIVE" 0.5
c "execute unless block 209 101 209 minecraft:oak_planks run say J_INSIDE_HOLLOWED" 0.4
c "execute in minecraft:the_end run kill @e[type=ender_dragon]" 0.8

# ============================ K. ГРЯДКА ====================================
c "fill 622 100 400 632 100 410 minecraft:dirt" 0.7
c "fill 622 101 400 632 103 410 minecraft:air" 0.7
c "setblock 630 100 405 minecraft:water" 0.4
c "setblock 626 100 405 minecraft:farmland[moisture=7]" 0.4
count 622 632 100 minecraft:farmland 400 410 K_FARMLAND_BEFORE
c "summon zombie 626 108 405 {PersistenceRequired:1b,Tags:[\"ngtr\"]}" 0.8
say "K_ZOMBIE_DROPPED"
sleep 8
count 622 632 100 minecraft:farmland 400 410 K_FARMLAND_AFTER
c "execute if block 626 100 405 minecraft:dirt run say K_TRAMPLED_TO_DIRT" 0.4
c "execute if block 626 100 405 minecraft:farmland run say K_FARMLAND_SURVIVED" 0.4
c "kill @e[type=zombie,tag=ngtr]" 0.3
say "SCENARIO7_${L}_DONE"
c "forceload remove 596 396 640 430" 0.5
c "execute in minecraft:the_end run forceload remove 180 180 240 240" 0.5
c "time resume" 0.3
