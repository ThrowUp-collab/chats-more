#!/bin/bash
# scenario5.sh LABEL   (LABEL = MOD or VANILLA, printed into every marker)
#
# Второй дискриминирующий A/B-сценарий для no-griefing 1.0.2.
#
# v3 — 31.12.2026, вечер: ПЕРЕПИСАН ПО ИТОГАМ ЖИВОГО ПРОГОНА v2.
# В v2 ванильный контроль сработал только в §A-клетке и §E, а §A-роза, §C и §D
# напечатали INVALID_VANILLA_* — то есть три секции были слепыми. Что нашлось
# живыми зондами (tests/scenarios/probe5*.sh, логи probe-vanilla.log):
#
#   * §A роза: `damage @e[type=zombie,tag=…] …` не работает, если селектор
#     матчит НЕСКОЛЬКО сущностей — /damage принимает ровно одну. Команда
#     молча ничего не делает, зомби живут, роз нет. Лечение:
#     `execute as @e[…,limit=1] run damage @s …` по одному. Проверено: 3/3 розы.
#   * §C лава: огонь ВОЗНИКАЕТ (зонд P2: 7 блоков на y100 и 23 на y101 через 40 с),
#     но к моменту замера в v2 (90 с) он уже догорел и потух — счётчик видел 0.
#     Лечение: замер ПО ХОДУ окна (два замера), а не только в конце, плюс
#     контроль «доски сгорели».
#   * §D файербол: «блейз, разозлённый големом» не стреляет — блейз в ванили
#     целится только в игроков, HurtByTargetGoal у него не заводится
#     (зонд P3: 0 фаерболов, 0 огня, блейз погиб от голема). Лечение:
#     детерминированный враждебный снаряд — `small_fireball` с `Owner:<UUID
#     зомби>`; UUID берём из чата сервера (`data get entity … UUID`), поэтому
#     игрок не нужен. Зонд P6/P7: ваниль — TNT взорван (806→763 блока земли),
#     огонь на досках появляется. Это же закрывает дыру «TNT от снаряда».
#   * §B End Crystal: секция БОЛЬШЕ НЕ СКИПАЕТСЯ. `execute in minecraft:the_end`
#     даёт не-null getDragonFight(), и огонь от кристалла в ванили реально
#     появляется (зонд: 10/10 замеров END_FIRE_AT_CRYSTAL, 1 блок огня).
#
# Правила стенда (проверено живьём, MC 26.4.1):
#   * Сначала VANILLA на СВЕЖЕМ мире, потом MOD. Каждый позитивный контроль
#     обязан сработать в ванили, иначе парный результат мода — INVALID, не PASS.
#   * геймрулы snake_case; doFireTick/doDaylightCycle больше нет; ночь — `time pause`.
#   * `gamerule fire_spread_radius_around_player -1` КРИТИЧЕН: при дефолтных 128
#     без игроков огонь не тикает вообще (ServerLevel.canSpreadFireAround).
#   * селекторы с x/y/z + distance= с консоли не матчат никого — tag= + limit=1.
#   * сущности тикают только в forceload-чанках; /damage принимает ОДНУ сущность.
#
# Аргументы/окружение:
#   NG_FIFO=/path/to/stdin.fifo   (по умолчанию /home/user/mcserver/stdin.fifo)
#   NG_LOG=/path/to/server.log    (нужен §D для UUID зомби; по умолчанию
#                                  /home/user/mcserver/server_stdout.log)
#
# Фикстуры: A x500..522 z400..422 | B Край (x0..8 z0..8, y70..78)
#           C x546..566 z398..414 | D x500..518 z426..440 | E x520..526 z446..452
# Runtime: ~7 минут на режим.
set -u
L=${1:-}
if [ -z "$L" ]; then echo "usage: NG_FIFO=... NG_LOG=... $0 MOD|VANILLA" >&2; exit 2; fi
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
LOG=${NG_LOG:-/home/user/mcserver/server_stdout.log}
[ -p "$F" ] || { echo "ERROR: $F is not a fifo - start the server with stdin from this fifo first" >&2; exit 2; }
c(){ echo "$1" > "$F"; sleep "${2:-0.35}"; }
VANILLA=0; [ "$L" = "VANILLA" ] && VANILLA=1
# предупреждение о слепом позитивном контроле — только в ванильном прогоне
blind(){ [ "$VANILLA" = "1" ] && c "execute if score total cnt matches 0 run say INVALID_VANILLA_$1" 0.4; return 0; }
blind_eq(){ [ "$VANILLA" = "1" ] && c "execute if score total cnt = ${1} cnt run say INVALID_VANILLA_$2" 0.4; return 0; }
# count X1 X2 Y BLOCK Z1 Z2 LABEL  - подсчёт по позициям (2D слой)
count(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.03
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5
}
# count3 X1 X2 Y1 Y2 Z1 Z2 BLOCK LABEL - подсчёт по объёму
count3(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for y in $(seq $3 $4); do for z in $(seq $5 $6); do
    c "execute if block $x $y $z $7 run scoreboard players add total cnt 1" 0.03
  done; done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$8" 0.5
}
# count_end X1 X2 Y BLOCK Z1 Z2 LABEL - то же, но в измерении Края
count_end(){
  c "scoreboard players set total cnt 0" 0.3
  for x in $(seq $1 $2); do for z in $(seq $5 $6); do
    c "execute in minecraft:the_end if block $x $3 $z $4 run scoreboard players add total cnt 1" 0.03
  done; done
  c "scoreboard players get total cnt" 0.5
  c "say COUNT_${L}_$7" 0.5
}
say(){ c "say $1" 0.4; }
kill_tag(){ c "kill @e[type=$1,tag=$2]" 0.3; }
clean_tags(){
  kill_tag wither ngwither; kill_tag zombie ngzombie
  kill_tag iron_golem nggolem; kill_tag silverfish ngsf
}

# ---------- чистый старт + детерминированное окружение ----------
clean_tags
c "gamerule mob_griefing true" 0.5
c "gamerule random_tick_speed 3" 0.5
c "gamerule fire_spread_radius_around_player -1" 0.5
c "time set midnight" 0.5
c "time pause" 0.5
c "scoreboard objectives add cnt dummy" 0.5
c "scoreboard objectives add mem dummy" 0.5
c "forceload add 500 400 570 460" 3

# ==========================================================================
# SECTION A. WITHER: визер-роза (блок vs предмет) + визер в кирпичной клетке
#            арена x500..522 z400..422, пол y99
# ==========================================================================
c "fill 500 99 400 522 99 422 minecraft:stone" 0.8

# Клетка: сплошной кирпич 3x3x6 (x510..512, y100..105, z410..412) + шахта 1x1
# (511, y100..104, 411). Клетка = ровно зона разрушения визера (±1 по x/z, y..y+3).
c "fill 510 100 410 512 105 412 minecraft:bricks" 0.7
c "fill 511 100 411 511 104 411 minecraft:air" 0.5
count3 510 512 100 105 410 412 minecraft:bricks WITHER_CAGE_BRICKS_BEFORE
c "scoreboard players operation cage mem = total cnt" 0.3

# Визер без Invulnerable: иначе /damage не проходит и destroyBlocksTick не взводится.
c "summon wither 511 100 411 {PersistenceRequired:1b,Tags:[\"ngwither\"]}" 0.8
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_SUMMONED" 0.4
c "execute unless entity @e[type=wither,tag=ngwither] run say INVALID_${L}_A_WITHER_MISSING" 0.4

# Позитивный контроль розы: зомби на ЗЕМЛЕ (роза выживает только на почве), вне клетки.
# v3: /damage принимает РОВНО ОДНУ сущность, поэтому бьём по одному через execute as.
c "fill 520 99 407 520 99 415 minecraft:dirt" 0.6
c "summon zombie 520 100 408 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "summon zombie 520 100 411 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "summon zombie 520 100 414 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "execute as @e[type=zombie,tag=ngzombie,limit=1] run damage @s 100 minecraft:wither by @e[type=wither,tag=ngwither,limit=1]" 0.8
c "execute as @e[type=zombie,tag=ngzombie,limit=1] run damage @s 100 minecraft:wither by @e[type=wither,tag=ngwither,limit=1]" 0.8
c "execute as @e[type=zombie,tag=ngzombie,limit=1] run damage @s 100 minecraft:wither by @e[type=wither,tag=ngwither,limit=1]" 0.8
say "WITHER_ROSE_ZOMBIES_KILLED"
sleep 5
c "execute if entity @e[type=zombie,tag=ngzombie] run say INVALID_${L}_A_ZOMBIE_SURVIVED" 0.4
count 519 521 100 minecraft:wither_rose 407 415 ROSE_BLOCK_AT_ZOMBIES
blind A_ROSE_BLOCK_ZERO
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=item] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_ITEM_ENTITIES" 0.5
c "scoreboard players get total cnt" 0.5
c "execute as @e[type=item] run data get entity @s Item.id" 0.6

# Визер ломает кирпич: взводим destroyBlocksTick уроном.
# vanilla: destroyBlocksTick = 20 → через ~1 с клетка внутри его бокса разрушена.
# mod: WitherBossMixin редиректит destroyBlock → клетка целая.
c "execute if entity @e[type=wither,tag=ngwither] run damage @e[type=wither,tag=ngwither,limit=1] 1 minecraft:generic" 0.8
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_HURT_FOR_DESTROY_TICK" 0.4
sleep 45
count3 510 512 100 105 410 412 minecraft:bricks WITHER_CAGE_BRICKS_AFTER
blind_eq cage A_CAGE_UNCHANGED
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_STILL_ALIVE" 0.4
kill_tag wither ngwither

# ==========================================================================
# SECTION B. END CRYSTAL: огонь в Краю (getDragonFight() != null)
# ==========================================================================
# v3: секция реально выполняется в измерении Края (в overworld она бы INVALID).
c "execute in minecraft:the_end run forceload add -16 -16 32 32" 2
c "execute in minecraft:the_end run fill 0 70 0 8 73 8 minecraft:stone" 0.8
c "execute in minecraft:the_end run fill 0 74 0 8 78 8 minecraft:air" 0.8
count_end 0 8 74 minecraft:fire 0 8 END_FIRE_BEFORE
c "execute in minecraft:the_end run summon minecraft:end_crystal 4 74 4" 0.8
c "execute in minecraft:the_end if entity @e[type=end_crystal] run say END_CRYSTAL_SUMMONED" 0.4
c "execute in minecraft:the_end unless entity @e[type=end_crystal] run say INVALID_${L}_B_CRYSTAL_MISSING" 0.4
for i in $(seq 1 8); do
  sleep 2
  c "execute in minecraft:the_end if block 4 74 4 minecraft:fire run say END_FIRE_AT_CRYSTAL" 0.12
  c "execute in minecraft:the_end if entity @e[type=end_crystal] run say END_CRYSTAL_ALIVE" 0.12
done
count_end 0 8 74 minecraft:fire 0 8 END_FIRE_AFTER
blind B_END_FIRE_ZERO
c "execute in minecraft:the_end run kill @e[type=end_crystal]" 0.5
c "execute in minecraft:the_end run forceload remove -16 -16 32 32" 0.5

# ==========================================================================
# SECTION C. LAVA вплотную к дощатой стене   (x546..566 z398..414)
# ==========================================================================
c "fill 546 99 398 566 99 414 minecraft:stone" 0.8
# коробка из дубовых досок: стены y100..y101 + крыша y102, внутри воздух
c "fill 548 100 400 564 100 412 minecraft:oak_planks" 0.8
c "fill 548 101 400 564 101 412 minecraft:oak_planks" 0.8
c "fill 548 102 400 564 102 minecraft:oak_planks" 0.8
c "fill 549 100 401 563 101 411 minecraft:air" 0.9
count 548 564 100 minecraft:oak_planks 400 412 LAVA_HOUSE_PLANKS_BEFORE
c "scoreboard players operation cage mem = total cnt" 0.3
# ЛАВА ВПЛОТНУЮ к западной стене (x548): иначе поток (2 блока в overworld) до стены
# не достаёт и LavaFluid.randomTick не находит горючих соседей → ваниль слепая.
c "setblock 549 100 406 minecraft:lava" 0.6
c "setblock 549 100 409 minecraft:lava" 0.6
say "LAVA_HOUSE_PLACED"
# v3: замер ПО ХОДУ (огонь в ванили вспыхивает и догорает за ~40 с), а не только в конце.
sleep 35
count 549 563 100 minecraft:fire 401 411 LAVA_HOUSE_FIRE_Y100_T35
count 549 563 101 minecraft:fire 401 411 LAVA_HOUSE_FIRE_Y101_T35
sleep 25
count 549 563 100 minecraft:fire 401 411 LAVA_HOUSE_FIRE_Y100_T60
count 549 563 101 minecraft:fire 401 411 LAVA_HOUSE_FIRE_Y101_T60
count 548 564 100 minecraft:oak_planks 400 412 LAVA_HOUSE_PLANKS_AFTER
# позитивный контроль §C: доски обязаны сгореть ИЛИ был огонь на одном из замеров
[ "$VANILLA" = "1" ] && c "execute if score total cnt = cage mem run say INVALID_VANILLA_C_PLANKS_UNCHANGED" 0.4

# ==========================================================================
# SECTION D. ВРАЖДЕБНЫЙ СНАРЯД: small_fireball с Owner=зомби → TNT и доски
# ==========================================================================
# Владелец снаряда берётся из чата: UUID суммоннутого зомби печатается
# в лог сервера (`data get entity … UUID`), оттуда его читает этот скрипт.
c "fill 500 99 426 518 99 440 minecraft:stone" 0.8
c "fill 500 100 426 518 100 440 minecraft:dirt" 0.8
c "fill 500 101 426 518 104 440 minecraft:air" 0.9
count 500 518 100 minecraft:dirt 426 440 D_DIRT_BEFORE
c "setblock 506 101 432 minecraft:tnt" 0.5
c "fill 512 101 434 512 103 436 minecraft:oak_planks" 0.6
c "execute if block 506 101 432 minecraft:tnt run say D_TNT_PLACED" 0.4
c "summon zombie 502 101 428 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngowner\"]}" 0.6
c "data get entity @e[type=zombie,tag=ngowner,limit=1] UUID" 1.2
sleep 1
OWNER=$(grep -o "entity data: \[I;[^]]*\]" "$LOG" 2>/dev/null | tail -1 | sed 's/entity data: //')
if [ -z "$OWNER" ]; then
  say "INVALID_${L}_D_NO_OWNER_UUID"
else
  c "summon minecraft:small_fireball 506 101 427 {Owner:$OWNER,Motion:[0.0,0.0,0.55]}" 0.8
  say "D_FIREBALL_AT_TNT_LAUNCHED"
  for i in $(seq 1 6); do
    sleep 1
    c "execute unless block 506 101 432 minecraft:tnt run say D_TNT_GONE" 0.12
  done
  c "summon minecraft:small_fireball 512 101 430 {Owner:$OWNER,Motion:[0.0,0.0,0.55]}" 0.8
  say "D_FIREBALL_AT_PLANKS_LAUNCHED"
  for i in $(seq 1 6); do
    sleep 1
    c "execute if block 512 101 433 minecraft:fire run say D_FIRE_ON_PLANKS" 0.12
    c "execute if block 512 100 433 minecraft:fire run say D_FIRE_ON_FLOOR" 0.12
  done
fi
count 500 518 100 minecraft:dirt 426 440 D_DIRT_AFTER
count 500 518 100 minecraft:fire 426 440 D_FIRE_Y100
count 500 518 101 minecraft:fire 426 440 D_FIRE_Y101
c "execute if block 506 101 432 minecraft:tnt run say D_TNT_REMAINS" 0.4
# позитивный контроль §D: в ванили враждебный фаербол обязан взорвать TNT
[ "$VANILLA" = "1" ] && c "execute if block 506 101 432 minecraft:tnt run say INVALID_VANILLA_D_TNT_NOT_PRIMED" 0.4
c "execute unless block 506 101 432 minecraft:tnt run say D_TNT_DESTROYED" 0.4

# ==========================================================================
# SECTION E. P0#8 серебряные чешуйницы (x520..526 z446..452)
# ==========================================================================
c "fill 520 100 446 526 100 452 minecraft:stone" 0.8
c "fill 520 102 446 526 102 452 minecraft:stone" 0.8
c "setblock 522 100 448 minecraft:infested_stone" 0.5
c "setblock 524 100 450 minecraft:infested_stone" 0.5
c "setblock 523 100 450 minecraft:infested_stone" 0.5
count 520 526 100 minecraft:infested_stone 446 452 INFESTED_BEFORE
c "scoreboard players operation inf mem = total cnt" 0.3
for i in 1 2 3 4 5 6; do
  c "summon silverfish 523 101 448 {PersistenceRequired:1b,Tags:[\"ngsf\"]}" 0.3
done
c "execute if entity @e[type=silverfish,tag=ngsf] run say SILVERFISH_SPAWNED" 0.4
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=silverfish,tag=ngsf] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_SILVERFISH_ENTITIES_BEFORE" 0.5
c "scoreboard players get total cnt" 0.5
c "scoreboard players operation sf mem = total cnt" 0.3
# notifyHurt() срабатывает только если у источника урона есть сущность ИЛИ damage
# type в теге always_triggers_silverfish (там ТОЛЬКО minecraft:magic).
# /damage принимает ровно ОДНУ сущность: селектор на нескольких молча отклоняется
# (в прогонах 31.12 это сделало §E слепой по чешуйницам), поэтому бьём через
# execute as ... run damage @s — команда выполняется по разу для каждого моба.
c "execute as @e[type=silverfish,tag=ngsf] run damage @s 1 minecraft:magic" 0.5
c "execute as @e[type=silverfish,tag=ngsf] run damage @s 1 minecraft:magic" 0.5
sleep 100
count 520 526 100 minecraft:infested_stone 446 452 INFESTED_AFTER
blind_eq inf E_INFESTED_UNCHANGED
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=silverfish,tag=ngsf] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_SILVERFISH_ENTITIES_AFTER" 0.5
c "scoreboard players get total cnt" 0.5
blind_eq sf E_SILVERFISH_COUNT_UNCHANGED

# ---------- что ожидать в каждом режиме ----------
# VANILLA: rose_block=3, rose_item=0 (всего предметов 4), cage_bricks_drop>0,
#          end_fire>0, fire_C>0 (на T35 или T60), D: TNT уничтожен, dirt убыл, огонь>0,
#          infested 3→5, при работающем /damage чешуйницы разбудятся и размножатся.
# MOD:     rose_block=0, rose_item=3 (всего предметов 5), cage_bricks_drop=0 (49→49),
#          end_fire=0, fire_C=0, D: TNT на месте, dirt не изменился, огонь=0,
#          infested 3→3, число чешуйниц не растёт.
say "SCENARIO5_${L}_EXPECT_IF_VANILLA: rose_block=3 rose_item=0 cage_bricks_drop>0 end_fire>0 fire_C>0 TNT_destroyed=1 D_fire>0 infested_drop=2 sf_grow=2"
say "SCENARIO5_${L}_EXPECT_IF_MOD: rose_block=0 rose_item=3 cage_bricks_drop=0 end_fire=0 fire_C=0 TNT_destroyed=0 D_fire=0 infested_drop=0 sf_grow=0"

# ---------- cleanup ----------
clean_tags
c "kill @e[type=item]" 0.4
c "forceload remove 500 400 570 460" 0.5
say "SCENARIO5_${L}_DONE"
c "time resume" 0.3
