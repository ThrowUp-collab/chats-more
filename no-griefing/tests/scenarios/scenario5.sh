#!/bin/bash
# scenario5.sh LABEL   (LABEL = MOD or VANILLA, printed into every marker)
#
# Second discriminating A/B scenario for no-griefing 1.0.2.
# v2 — 31.12.2026: переработан после аудита по байткоду реального server-26.4.1.jar
# (см. docs/audit-2026-12-31-chat6.md). Что изменилось против v1 и почему:
#
#   * A (визер). В v1 визер суммонился с Invulnerable:1b, а «взвод» destroyBlocksTick
#     делался через /damage — но WitherBoss.hurtServer выходит на isInvulnerableTo()
#     ДО строки `destroyBlocksTick = 20`, т.е. таймер никогда не взводился и ваниль
#     тоже ничего не ломала. Кроме того зона разрушения визера — ±1 блок по x/z и
#     +3 по y от его позиции, поэтому оболочка 504..518 была для него недосягаема,
#     а сам он спавнился внутри 3x3 соул-сэнда. Теперь: визер без Invulnerable,
#     стоит в кирпичной «клетке» 1x1 (клетка = ровно его зона разрушения), соул-сэнд
#     убран. /summon-визер НЕ имеет спавн-неуязвимости (makeInvulnerable() зовёт
#     только WitherSkullBlock при сборке из черепов) — ждать 11 с не нужно.
#   * B (End Crystal). Огонь ставится только при ServerLevel.getDragonFight() != null,
#     т.е. только в Краю. В overworld секция принципиально INVALID, поэтому она больше
#     не тратит время: печатается SKIP_B_NEEDS_END.
#   * C (лава). В v1 лава стояла в 6–8 блоках от стен, а поток лавы в overworld —
#     2 блока (LavaFluid.getSlopeFindDistance == 2), поэтому ваниль тоже не поджигала.
#     Теперь лава стоит вплотную к дощатой стене.
#   * D (файербол). Блейз в ванили целится только в игроков (IronGolem в его целях нет),
#     поэтому голем-мишень не работал. Теперь голем «бьёт» блейза
#     (`damage <blaze> … by <golem>`) — срабатывает HurtByTargetGoal, блейз стреляет.
#     Маркеры TNT/доски переведены в «наблюдение»: они не гарантированы геометрией
#     и критерием не являются (TNT-от-снаряда остаётся непокрытым, см. docs/…).
#   * E (чешуйницы). notifyHurt() вызывается только если у источника урона есть
#     сущность ИЛИ damage type в теге always_triggers_silverfish (а там только
#     magic). В v1 били `minecraft:mob_attack` без `by` → цель не взводилась.
#     Теперь бьём `minecraft:magic` и считаем только тегированных чешуйниц.
#   * В ванильном прогоне секции сами печатают INVALID_VANILLA_*, если позитивный
#     контроль не сработал, — «нет эффекта в ванили» нельзя спутать с PASS мода.
#
# SAME RULES AS scenario4 (проверено живьём 31.12.2026, MC 26.4.1):
#   * Run VANILLA first on a FRESH world. Every POSITIVE CONTROL must fire in vanilla,
#     otherwise the matching MOD result is INVALID, not PASS.
#   * gamerule ids snake_case; нет doFireTick / doDaylightCycle; ночь — `time pause`.
#   * `gamerule fire_spread_radius_around_player -1` КРИТИЧЕН: при дефолтных 128 и
#     отсутствии игроков огонь не тикает вообще (ServerLevel.canSpreadFireAround).
#   * селекторы с x/y/z + distance= с консоли не матчат никого — tag= + limit=1.
#   * сущности тикают только в forceload-чанках.
#   * `time pause` — не «заморозка мира», а пауза игрового времени; тики идут.
#
# Фикстуры (x 500..570, z 400..460, не пересекаются):
#       A  x500..522 z400..422   арена визера, кирпичная клетка 510..512 z410..412
#       A' x519..522 z407..415   зомби на земле + проверка розы
#       C  x546..566 z398..414   дощатый «дом» с лавой у стены
#       D  x500..518 z426..440   блейз → голем, доски, TNT
#       E  x520..526 z446..452   чешуйницы + заражённый камень
#
# Runtime: ~7–9 минут на режим (B пропускается, D 90 с, E 100 с).
# Server stdin подаётся через тот же fifo-харнес, что и scenario4:
#   NG_FIFO=/path/to/stdin.fifo ./scenario5.sh MOD
set -u
L=${1:-}
if [ -z "$L" ]; then echo "usage: NG_FIFO=... $0 MOD|VANILLA" >&2; exit 2; fi
F=${NG_FIFO:-/home/user/mcserver/stdin.fifo}
[ -p "$F" ] || { echo "ERROR: $F is not a fifo - start the server with stdin from this fifo first (see docs/PLAN.md Phase 0)" >&2; exit 2; }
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
say(){ c "say $1" 0.4; }
kill_tag(){ c "kill @e[type=$1,tag=$2]" 0.3; }
clean_tags(){
  kill_tag wither ngwither; kill_tag zombie ngzombie
  kill_tag iron_golem nggolem; kill_tag blaze ngblaze; kill_tag silverfish ngsf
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

# ---------- проверка, что тестовый объём пуст ----------
c "scoreboard players set total cnt 0" 0.3
for x in 500 522 527 545 567; do for z in 422 425 441 445 455; do
  c "execute if block $x 101 $z minecraft:stone run scoreboard players add total cnt 1" 0.05
done; done
c "say SCENARIO5_PREEXISTING_STONE_ABOVE"
c "scoreboard players get total cnt" 0.5

# ==========================================================================
# SECTION A. WITHER: визер-роза (блок vs предмет) + визер в кирпичной клетке
#            арена x500..522 z400..422, пол y99
# ==========================================================================
c "fill 500 99 400 522 99 422 minecraft:stone" 0.8

# Клетка: сплошной кирпич 3x3x6 (x510..512, y100..105, z410..412) + шахта 1x1
# (511, y100..104, 411). Клетка = ровно зона разрушения визера (±1 по x/z, y..y+3),
# поэтому ванильная ветка destroyBlocksTick гарантированно долбит именно её.
c "fill 510 100 410 512 105 412 minecraft:bricks" 0.7
c "fill 511 100 411 511 104 411 minecraft:air" 0.5
count3 510 512 100 105 410 412 minecraft:bricks WITHER_CAGE_BRICKS_BEFORE
c "scoreboard players operation cage mem = total cnt" 0.3

# Визер без Invulnerable: иначе /damage не проходит и destroyBlocksTick не взводится.
c "summon wither 511 100 411 {PersistenceRequired:1b,Tags:[\"ngwither\"]}" 0.8
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_SUMMONED" 0.4
c "execute unless entity @e[type=wither,tag=ngwither] run say INVALID_${L}_A_WITHER_MISSING" 0.4

# Позитивный контроль розы: зомби на ЗЕМЛЕ (роза выживает только на почве), вне клетки,
# x520. Убиваем уроном `by <wither>` — kill credit уходит визеру
# (LivingEntity.resolveMobResponsibleForDamage → setLastHurtByMob, проверено по байткоду).
c "fill 520 99 407 520 99 415 minecraft:dirt" 0.6
c "summon zombie 520 100 408 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "summon zombie 520 100 411 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "summon zombie 520 100 414 {PersistenceRequired:1b,NoAI:1b,Tags:[\"ngzombie\"]}" 0.4
c "execute if entity @e[type=wither,tag=ngwither] run damage @e[type=zombie,tag=ngzombie] 100 minecraft:wither by @e[type=wither,tag=ngwither,limit=1]" 0.8
say "WITHER_ROSE_ZOMBIES_KILLED"
sleep 5
# VANILLA (mob_griefing=true) обязан поставить 3 блока розы, MOD 1.0.2 — ни одного,
# зато обязан выкинуть предметы. Обе ветки байткод-подтверждены.
count 519 521 100 minecraft:wither_rose 407 415 ROSE_BLOCK_AT_ZOMBIES
blind A_ROSE_BLOCK_ZERO
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=item] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_ITEM_ENTITIES" 0.5
c "scoreboard players get total cnt" 0.5
c "execute if entity @e[type=item,nbt={Item:{id:\"minecraft:wither_rose\"}}] run say ROSE_ITEM_FOUND_ANYWHERE" 0.5

# Визер ломает кирпич: взводим destroyBlocksTick уроном (визер больше не неуязвим).
# vanilla: destroyBlocksTick = 20 → через ~1 с клетка внутри его бокса разрушена.
# mod: WitherBossMixin редиректит destroyBlock → клетка целая.
c "execute if entity @e[type=wither,tag=ngwither] run damage @e[type=wither,tag=ngwither] 1 minecraft:generic" 0.8
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_HURT_FOR_DESTROY_TICK" 0.4
sleep 60
count3 510 512 100 105 410 412 minecraft:bricks WITHER_CAGE_BRICKS_AFTER
blind_eq cage A_CAGE_UNCHANGED
c "execute if entity @e[type=wither,tag=ngwither] run say WITHER_STILL_ALIVE" 0.4

# ==========================================================================
# SECTION B. END CRYSTAL ambient fire — только Край
# ==========================================================================
# EndCrystal.tick ставит огонь только при ServerLevel.getDragonFight() != null,
# т.е. в измерении Края. В overworld секция INVALID by design → не тратим время.
say "SKIP_${L}_B_NEEDS_END_DIMENSION"

# ==========================================================================
# SECTION C. LAVA вплотную к дощатой стене   (x546..566 z398..414)
# ==========================================================================
c "fill 546 99 398 566 99 414 minecraft:stone" 0.8
# коробка из дубовых досок: стены y100..y101 + крыша y102, внутри воздух
c "fill 548 100 400 564 100 412 minecraft:oak_planks" 0.8
c "fill 548 101 400 564 101 412 minecraft:oak_planks" 0.8
c "fill 548 102 400 564 102 minecraft:oak_planks" 0.8
c "fill 549 100 401 563 101 411 minecraft:air" 0.9
# ЛАВА ВПЛОТНУЮ к западной стене (x548): иначе поток (2 блока в overworld) до стены
# не достаёт и LavaFluid.randomTick не находит горючих соседей → ваниль слепая.
c "setblock 549 100 406 minecraft:lava" 0.6
c "setblock 549 100 409 minecraft:lava" 0.6
say "LAVA_HOUSE_PLACED"
sleep 90
count 549 563 100 minecraft:fire 401 411 LAVA_HOUSE_FIRE_Y100
blind C_FIRE_ZERO
c "scoreboard players set total cnt 0" 0.3
for x in $(seq 549 563); do for z in $(seq 401 411); do
  c "execute if block $x 101 $z minecraft:fire run scoreboard players add total cnt 1" 0.02
done; done
c "say COUNT_${L}_LAVA_HOUSE_FIRE_Y101" 0.5
c "scoreboard players get total cnt" 0.5
count 548 564 100 minecraft:oak_planks 400 412 LAVA_HOUSE_PLANKS_Y100_AFTER

# ==========================================================================
# SECTION D. HOSTILE FIREBALL: блейз → голем (x500..518 z426..440)
# ==========================================================================
c "fill 500 99 426 518 99 440 minecraft:stone" 0.8
c "fill 502 100 428 516 100 428 minecraft:oak_planks" 0.8
c "setblock 506 100 432 minecraft:tnt" 0.5
c "setblock 506 100 438 minecraft:tnt" 0.5
c "summon iron_golem 514 100 436 {PersistenceRequired:1b,NoAI:1b,Tags:[\"nggolem\"]}" 0.5
c "summon blaze 503 100 436 {PersistenceRequired:1b,Tags:[\"ngblaze\"]}" 0.6
c "execute if entity @e[type=blaze,tag=ngblaze] run say BLAZE_SPAWNED" 0.4
c "execute if entity @e[type=iron_golem,tag=nggolem] run say GOLEM_TARGET_SPAWNED" 0.4
# Блейз в ванили целится только в игроков — заставляем его взять голема в цели:
# HurtByTargetGoal срабатывает, когда по блейзу бьёт именно голем.
c "damage @e[type=blaze,tag=ngblaze] 1 minecraft:mob_attack by @e[type=iron_golem,tag=nggolem,limit=1]" 0.6
say "BLAZE_PROVOKED_BY_GOLEM"
sleep 90
count 500 518 100 minecraft:fire 427 440 FIREBALL_FIRE_Y100
blind D_FIRE_ZERO
c "scoreboard players set total cnt 0" 0.3
for x in $(seq 500 518); do for z in $(seq 427 440); do
  c "execute if block $x 101 $z minecraft:fire run scoreboard players add total cnt 1" 0.02
done; done
c "say COUNT_${L}_FIREBALL_FIRE_Y101" 0.5
c "scoreboard players get total cnt" 0.5
# наблюдение (не критерий): TNT и доски стоят далеко от точки попадания
c "execute if block 506 100 432 minecraft:tnt run say OBS_FIREBALL_TNT_1_REMAINS" 0.4
c "execute if block 506 100 438 minecraft:tnt run say OBS_FIREBALL_TNT_2_REMAINS" 0.4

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
# Взводим цель: notifyHurt() вызывается только если у источника урона есть сущность
# ИЛИ damage type в теге always_triggers_silverfish (там ТОЛЬКО minecraft:magic).
c "damage @e[type=silverfish,tag=ngsf] 1 minecraft:magic" 0.5
c "damage @e[type=silverfish,tag=ngsf] 1 minecraft:magic" 0.5
sleep 100
count 520 526 100 minecraft:infested_stone 446 452 INFESTED_AFTER
blind_eq inf E_INFESTED_UNCHANGED
c "scoreboard players set total cnt 0" 0.3
c "execute as @e[type=silverfish,tag=ngsf] run scoreboard players add total cnt 1" 0.4
c "say COUNT_${L}_SILVERFISH_ENTITIES_AFTER" 0.5
c "scoreboard players get total cnt" 0.5
blind_eq sf E_SILVERFISH_COUNT_UNCHANGED

# ---------- что ожидать в каждом режиме ----------
say "SCENARIO5_${L}_EXPECT_IF_VANILLA: rose_block=3 rose_item=0 cage_bricks_drop>0 fire_C>0 fire_D>0 infested_drop=3 sf_grow=3"
say "SCENARIO5_${L}_EXPECT_IF_MOD: rose_block=0 rose_item>0 cage_bricks_drop=0 fire_C=0 fire_D=0 infested_drop=0 sf_grow=0"

# ---------- cleanup ----------
clean_tags
c "gamerule fire_spread_radius_around_player 128" 0.5
c "forceload remove 500 400 570 460" 0.5
say "SCENARIO5_${L}_DONE"
c "time resume" 0.3
