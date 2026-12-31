#!/bin/bash
# scenario6.sh LABEL   (LABEL = MOD or VANILLA)
#
# Проверки «разрешённого» поведения, которых не было в scenario4/5:
#   F. ЧЕМ можно взводить TNT (требование владельца мода: «случайный огонь — нет,
#      моё огниво / рычаг / кнопка / ферма — да»):
#      F1 редстоун-блок вплотную (аналог рычага/кнопки)
#      F2 раздатчик с огнивом (ближайший скриптуемый аналог «кликнул огнивом сам»;
#         у игрока это TntBlock.useItemOn, у раздатчика — свой DispenseItemBehavior)
#      F3 случайный огонь рядом (в ванили взводит, в моде НЕ должен)
#      F4 нажимная плита над TNT + моб на ней = механизм ловушки пустынной пирамиды
#   G. ВЫТАПТЫВАНИЕ ГРЯДКИ: враждебный моб падает на farmland.
#   H. Настоящая пустынная пирамида: /place structure + поиск TNT в центральной
#      колонке + попытка взвести (если TNT найден).
#
# Правила стенда те же, что в scenario4/5 (snake_case геймрулы, forceload,
# селекторы по tag, /damage принимает одну сущность).
#
#   NG_FIFO=/path/to/stdin.fifo ./scenario6.sh MOD|VANILLA
# Runtime: ~3–4 минуты на режим.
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
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.03
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5; }

clean(){
  c "kill @e[type=zombie]" 0.3; c "kill @e[type=tnt]" 0.4
}
clean
c "gamerule mob_griefing true" 0.5
c "gamerule random_tick_speed 3" 0.5
c "gamerule fire_spread_radius_around_player -1" 0.5
c "time set midnight" 0.4; c "time pause" 0.4
c "scoreboard objectives add cnt dummy" 0.5
c "forceload add 596 396 660 412" 3
c "forceload add 690 390 730 430" 3
c "fill 596 99 396 660 99 412 minecraft:stone" 0.9
c "fill 596 100 396 660 103 412 minecraft:dirt" 0.9
c "fill 596 104 396 660 108 412 minecraft:air" 0.9

# ======================= F1: редстоун (рычаг/кнопка) ======================
c "setblock 602 101 402 minecraft:tnt" 0.4
count 600 604 100 minecraft:dirt 400 404 F1_DIRT_BEFORE
c "setblock 603 101 402 minecraft:redstone_block" 0.4
c "execute if block 602 101 402 minecraft:tnt run say F1_TNT_INTACT_EARLY" 0.4
sleep 6
c "execute if block 602 101 402 minecraft:tnt run say F1_TNT_INTACT" 0.4
c "execute unless block 602 101 402 minecraft:tnt run say F1_TNT_GONE" 0.4
count 600 604 100 minecraft:dirt 400 404 F1_DIRT_AFTER

# ======================= F2: раздатчик с огнивом ==========================
c "setblock 609 101 402 minecraft:tnt" 0.4
c "setblock 608 101 402 minecraft:dispenser[facing=east]{Items:[{Slot:0b,id:\"minecraft:flint_and_steel\",count:1}]}" 0.8
c "execute if block 608 101 402 minecraft:dispenser run say F2_DISPENSER_PLACED" 0.4
count 607 611 100 minecraft:dirt 400 404 F2_DIRT_BEFORE
c "setblock 607 101 402 minecraft:redstone_block" 0.5
sleep 6
c "execute if block 609 101 402 minecraft:tnt run say F2_TNT_INTACT" 0.4
c "execute unless block 609 101 402 minecraft:tnt run say F2_TNT_GONE" 0.4
count 607 611 100 minecraft:dirt 400 404 F2_DIRT_AFTER

# ======================= F3: случайный огонь рядом ========================
c "setblock 617 101 402 minecraft:tnt" 0.4
count 615 619 100 minecraft:dirt 400 404 F3_DIRT_BEFORE
c "setblock 616 101 402 minecraft:fire" 0.4
c "setblock 617 102 402 minecraft:fire" 0.4
say "F3_FIRE_PLACED"
sleep 20
c "execute if block 617 101 402 minecraft:tnt run say F3_TNT_INTACT" 0.4
c "execute unless block 617 101 402 minecraft:tnt run say F3_TNT_GONE" 0.4
count 615 619 100 minecraft:dirt 400 404 F3_DIRT_AFTER

# ================= F4: нажимная плита + моб (ловушка пирамиды) ============
c "setblock 625 100 402 minecraft:tnt" 0.4
c "setblock 625 101 402 minecraft:stone_pressure_plate" 0.4
count 623 627 100 minecraft:dirt 400 404 F4_DIRT_BEFORE
c "summon zombie 625 101 402 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngplate\"]}" 0.6
c "execute if entity @e[type=zombie,tag=ngplate] run say F4_MOB_ON_PLATE" 0.4
sleep 6
c "execute if block 625 100 402 minecraft:tnt run say F4_TNT_INTACT" 0.4
c "execute unless block 625 100 402 minecraft:tnt run say F4_TNT_GONE" 0.4
count 623 627 100 minecraft:dirt 400 404 F4_DIRT_AFTER
c "kill @e[type=zombie,tag=ngplate]" 0.3

# ======================= G: вытаптывание грядки ===========================
c "fill 632 100 400 636 100 404 minecraft:dirt" 0.6
# вода рядом обязательна: без неё farmland сам превращается в землю по random tick
# (FarmlandBlock.randomTick → turnToBaseBlock(null,...)), и замер ловит уже землю.
c "setblock 636 100 401 minecraft:water" 0.4
c "setblock 634 100 402 minecraft:farmland[moisture=7]" 0.4
count 632 636 100 minecraft:farmland 400 404 G_FARMLAND_BEFORE
c "summon zombie 634 106 402 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngfall\"]}" 0.8
say "G_ZOMBIE_DROPPED"
sleep 6
count 632 636 100 minecraft:farmland 400 404 G_FARMLAND_AFTER
c "execute if block 634 100 402 minecraft:dirt run say G_FARMLAND_TURNED_TO_DIRT" 0.4
c "execute if block 634 100 402 minecraft:farmland run say G_FARMLAND_PRESERVED" 0.4
c "kill @e[type=zombie,tag=ngfall]" 0.3

# ======================= H: настоящая пустынная пирамида ==================
c "fill 696 100 396 716 100 416 minecraft:sandstone" 0.9
c "place structure minecraft:desert_pyramid 698 101 398" 1.5
say "H_STRUCTURE_PLACED"
# центральная колонка 3x3 от 8 блоков ниже основания до 14 выше него:
# и TNT (сокровищница внизу), и нажимная плита (ловушка) должны попасть в скан
for dx in 9 10 11; do for dz in 9 10 11; do
  for dy in $(seq -8 14); do
    c "execute if block $((698+dx)) $((101+dy)) $((398+dz)) minecraft:tnt run say H_TNT_$((698+dx))_$((101+dy))_$((398+dz))" 0.03
    c "execute if block $((698+dx)) $((101+dy)) $((398+dz)) minecraft:stone_pressure_plate run say H_PLATE_$((698+dx))_$((101+dy))_$((398+dz))" 0.03
  done
done; done
# объёмный счёт TNT вокруг центра (x704..714, y93..102, z404..414)
c "scoreboard players set total cnt 0" 0.3
for x in $(seq 704 714); do for y in $(seq 93 102); do for z in $(seq 404 414); do
  c "execute if block $x $y $z minecraft:tnt run scoreboard players add total cnt 1" 0.03
done; done; done
c "scoreboard players get total cnt" 0.5
c "say COUNT_${L}_H_TNT_IN_PYRAMID" 0.5
say "SCENARIO6_${L}_DONE"
clean
c "forceload remove 596 396 660 412" 0.4
c "forceload remove 690 390 730 430" 0.4
c "time resume" 0.3
