# Changelog — no-griefing

## 1.0.2 — 2026-12-31 (исходники + JAR + первый живой A/B-прогон)

Исправления по итогам pre-check и живого A/B-прогона 31.12.2026, плюс правки
после аудита чата 6 (см. `docs/audit-2026-12-31-chat6.md`).

### Артефакт

`artifacts/no-griefing-1.0.2.jar` (21 470 байт),
SHA-256 `8372f4714a57aa2e7bdde7658685f687d1bb4125d05119aef7a0d581988c8d44`.
Собран `./gradlew build` — Gradle 9.9.3, Fabric Loom 1.19.7, Temurin JDK 25,
`BUILD SUCCESSFUL in 6m 3s`; `fabric.mod.json.version = 1.0.2`; 20 миксин-классов
в архиве. В 26.4.1 нет маппингов (`Mappings not present!`), поэтому Loom не делает
`remapJar` — это ожидаемо, обычный `jar` и есть готовый мод.

### Живая проверка (Fabric 26.4.1, flat/seed 424242, JDK 25) — см. `docs/verification-2026-12-31-live.md`

- Мод грузится: `Loading 5 mods … no_griefing 1.0.2`; все 20 целевых классов
  (включая `EnderDragon`, `WitherBoss`, `EndCrystal`, `FireBlock`, `LavaFluid`,
  `Silverfish*`, `EatBlockGoal`, `BreakDoorGoal`) загружены командами — **ни одного
  `Mixin apply failed` и ни одного исключения**.
- **Крипер, одинаковые `dirt`-платформы**: VANILLA `T3_DIRT_CENTER_BROKEN`,
  MOD `M3_DIRT_CENTER_INTACT` (сущность исчезает в обоих случаях, т.е. взрыв и урон
  на месте, ломаются только блоки).
- **Визер-роза**: VANILLA с `mob_griefing=true` → `V6_ROSE_BLOCK` (блок, предмета нет);
  MOD → `M6/M7_NO_ROSE_BLOCK` + **ровно один** предмет `minecraft:wither_rose`
  (+ `rotten_flesh`). Фикс подтверждён поведенчески, а не только байткодом.
- Логи: `tests/logs/smoke-2026-12-31/`.

### Исправлено

1. **Визер-роза (`LivingEntityMixin`)** — подтверждённый баг 1.0.1.
   `createWitherRose(killer)` в MC 26.4.1 ставит флаг `plantedWitherRose = true`
   **безусловно** сразу после `level.setBlockAndUpdate(pos, state)` (возврат
   игнорируется). Старый миксин отменял `setBlockAndUpdate` (возвращал
   `false`) — значит блок не ставился, а флаг всё равно становился `true`, и
   ветка выпадения предмета не выполнялась: **роза исчезала бесследно**, хотя
   README обещал дроп предметом.
   Теперь миксин перехватывает чтение геймрула
   `GameRules.get(GameRules.MOB_GRIEFING)` в этом методе и подменяет его на
   `false`, когда `killer` — враждебный (`NoGriefing.isHostile(killer)`).
   Ветка пропускается целиком: блок не ставится, `plantedWitherRose` остаётся
   `false`, роза выпадает предметом — ровно ванильное поведение при
   `mob_griefing=false`. (Проверено по байткоду: см.
   `docs/no-griefing-precheck-minecraft-mod-4.md` §3.3 и
   `docs/mixin-audit-2026-12-31.md`.)

2. **Дракон (`EnderDragonMixin`) — приведение к ванильной семантике, НЕ исправление бага.**
   Изначально это подавалось как «найденный аудитом баг»: будто старый редирект
   `ServerLevel.removeBlock → false` оставлял `hitWall=false`, из-за чего дракон «не получал
   урон от столкновения и не обходил стены». Проверка по настоящему `server-26.4.1.jar`
   (аудит 31.12.2026 вечера) это **опровергла**: `checkWalls` возвращает `boolean`, он
   складывается в `EnderDragon.inWall`, а поле `inWall` в 26.4.1 **никто не читает** —
   ни в `server.jar`, ни в `client.jar` нет ни одной ссылки, кроме записи внутри самого
   `EnderDragon`. То есть в 1.0.1 блоки и так не ломались, а единственное отличие было
   в отсутствии `levelEvent(2008)` (частицы/звук «дракон ломает блок»), что мод и хотел.
   Правка 1.0.2 всё равно оставлена — не как «фикс бага», а как более чистая реализация:
   редирект `GameRules.get(MOB_GRIEFING)` → `false` воспроизводит ванильную ветку
   `hitWall = true; continue`, т.е. ровно поведение `mob_griefing=false`, без обхода
   `removeBlock`.

### Добавлено

- `tests/scenarios/scenario5.sh` — дискриминирующий A/B-сценарий для
  непокрытых ранее миксинов и фикса 1.0.2 (**v2, переработан после аудита**):
  - §A визер-роза (блок vs предмет) + визер в кирпичной клетке 1x1, которая
    совпадает с его зоной разрушения (v1 была слепой: визер был `Invulnerable`
    и не мог достать до оболочки);
  - §B огонь от End Crystal — **скипается** в overworld (`getDragonFight()==null`),
    нужен прогон в Краю;
  - §C лава **вплотную** к дощатой стене (в v1 стояла в 6–8 блоках, а поток лавы
    в overworld — 2 блока, поэтому ваниль не поджигала);
  - §D враждебный файербол: блейз получает цель через `HurtByTargetGoal`
    (ваниль-блейз целится только в игроков) — маркеры TNT/доски переведены
    в «наблюдение», критерий — счётчик огня;
  - §E P0#8 пробуждение чешуйниц: урон `minecraft:magic` (только он в теге
    `always_triggers_silverfish`) + счётчики только по тегированным чешуйницам;
  - в ванильном прогоне секции сами печатают `INVALID_VANILLA_*`, если позитивный
    контроль не сработал.
- `docs/mixin-audit-2026-12-31.md` — аудит всех 20 миксинов по декомпилу
  MC 26.4.1, выполненный без сборки.
- `tools/check_static.py` — проверяет наличие `scenario5.sh`.

### Изменено

- `gradle.properties`: `version=1.0.2`.
- Документация приведена в соответствие (README, HANDOFF, PLAN, CHANGELOG).

- `docs/audit-2026-12-31-chat6.md` — аудит экспорта `майн мод 6.json`: что из
  утверждений подтверждается байткодом, что нет (и почему пришлось переделать
  сценарий 5).

### Не проверено

- Полные живые прогоны `scenario4.sh` и `scenario5.sh` (v2) в VANILLA → MOD — следующий шаг.
  Живьём на 1.0.2 пока проверены только два среза: крипер (блоки) и визер-роза.
- `EndCrystal`-огонь в свежем overworld ванилой не воспроизводится (нужен Край).
- `HostileProjectileBlockMixin` для `TntBlock`: детерминированной фикстуры
  «вражеский снаряд попадает прямо в TNT» пока нет (в §D это «наблюдение»).

## 1.0.1 — 2026-12-30

- Исправлены эндермены: оба goal (`EndermanTakeBlockGoal`, `EndermanLeaveBlockGoal`)
  отключаются безусловно для всех эндерменов (в 1.0.0 проверялась злость, но
  блоки таскает именно спокойный эндермен).
- `SilverfishMergeWithStoneGoalMixin`: подменяется только чтение
  `GameRules.MOB_GRIEFING`; остальные правила и `super.canUse()` работают.
- Удалены `AbstractThrownPotionMixin` и мёртвый `EndermanGoalsMixin.java`
  (осталось 20 миксинов).
- Обновлены `fabric.mod.json`, README, HANDOFF.

## 1.0.0 — 2026-12-30

Первая версия из экспорта чата `MINECRAFT MOD` (21 миксин). Собрана, JAR
`no-griefing-1.0.0.jar` лежит в `artifacts/workspace-1.0.0.zip`.

### Замечания для будущих прогонов (найдено на живом стенде)

- В 26.4.1 геймрул называется `mob_griefing` (snake_case): `gamerule mobGriefing true`
  даёт `Incorrect argument for command`.
- **Камень — плохая мишень для крипера**: `blast_resistance 6.0` выживает при
  `ExplosionRadius:3` и в ванили, поэтому «камень цел» = PASS в обеих ветках, т.е.
  проверка слепая. Считать `dirt` (0.5) или листву, как в `scenario4.sh`.
- `createWitherRose` достижим только с `WitherBoss`-убийцей (пиллагер/игрок ветку не
  запускают) — фикстура §A в `scenario5.sh` это уже учитывает.
- `damage … by @e[type=…,tag=…]` с несуществующим селектором печатает
  `No entity was found` и урона не наносит: тег убийцы надо проверять до замера.
- Предметы надёжнее считать через `execute as @e[type=item] run data get entity @s Item.id`,
  чем через NBT-селектор с кавычками (экранирование при передаче в FIFO).
