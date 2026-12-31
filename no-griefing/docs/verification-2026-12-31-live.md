# Живая проверка 1.0.2 — 31.12.2026 (вечер)

Отличие от всех предыдущих отчётов: **здесь нет ничего, что не было бы получено
на реально запущенном сервере**. Ни одного утверждения «по декомпилу».

## Стенд

| Что | Значение |
|---|---|
| Minecraft | 26.4.1 (server jar от Mojang, деобфусцированный) |
| Загрузчик | Fabric Loader 0.20.1, installer 2.0.1, sponge-mixin 0.17.5+mixin.0.8.7 |
| Java | Temurin JDK 25.0.5.1+2 |
| Мод | `no-griefing-1.0.2.jar`, SHA-256 `8372f4714a57aa2e7bdde7658685f687d1bb4125d05119aef7a0d581988c8d44` |
| Мир | `minecraft:flat`, seed 424242, `online-mode=false`, порт 25566 |
| Память | `-Xms512M -Xmx1100M` (в песочнице 2 ГБ RAM) |
| Команды | через FIFO `/home/user/mcserver/stdin.fifo` (`tests/harness/start-server.sh`) |

Сборка мода: `./gradlew build` → **BUILD SUCCESSFUL in 6m 3s** (Gradle 9.9.3,
Fabric Loom 1.19.7, JDK 25), задачи `compileJava … jar … build`, JAR 21 470 байт,
`fabric.mod.json.version = 1.0.2`, в архиве 20 миксин-классов + `no_griefing.mixins.json`.
Заметка: в 26.4.1 нет маппингов (`Mappings not present!`), поэтому Loom не запускает
`remapJar` — артефакт это обычный `jar`, и это нормально.

## Прогон 1 — MOD 1.0.2, загрузка всех целевых классов

Загрузчик: `Loading 5 mods: fabricloader 0.20.1, mixinextras 0.5.5, java 25,
minecraft 26.4.1, no_griefing 1.0.2`.

Командами `/summon` и `/setblock` принудительно загружены классы **всех** целей
миксинов: creeper, enderman, silverfish, blaze, ravager, iron_golem,
zombie_villager, vindicator, zombie, sheep, bat, wither, end_crystal,
small_fireball, primed tnt, `farmland`, `campfire`, `fire`, `lava`, `dirt`,
`stone` (fill 330 блоков), деревенский житель, и **ender_dragon** через
`execute in minecraft:the_end run summon minecraft:ender_dragon 0 80 0`.

Результат: **ни одного** `Mixin apply … failed`, ни одного `Exception`, ни одного
`MixinTransformerError` в логе. Единственная `ERROR`-строка —
`No key layers in MapLike[{}]` — это артефакт `generator-settings={}` в
`server.properties` (плоский мир без слоёв), к моду отношения не имеет.

> Лог этого прогона был перезаписан копированием (ошибка стенда), поэтому в
> `tests/logs/smoke-2026-12-31/` его нет; выписки выше — из консоли прогона.
> Данные ниже (прогоны 2–5) сохранены полностью.

## Прогон 2–3 — крипер: VANILLA vs MOD (одинаковая геометрия)

Фикстура (обе стороны): `fill 610 99 400 616 99 406 stone`,
`fill 610 100 400 616 100 406 dirt`, `kill @e[type=creeper]`,
`summon creeper 613 101 403 {ignited:1b,ExplosionRadius:3b,Fuse:0s}`,
ожидание 9 с, затем проверки.

| Проверка | VANILLA (`vanilla-creeper.log`) | MOD 1.0.2 (`mod-1.0.2.log`) |
|---|---|---|
| `T3_CREEPER_GONE` / `M3_CREEPER_GONE` | да | да |
| центр `613 100 403` | **`T3_DIRT_CENTER_BROKEN`** | **`M3_DIRT_CENTER_INTACT`** |
| угол `610 100 400` | — | `M3_DIRT_CORNER_INTACT` |

Вывод: крипер в моде **взрывается** (сущность исчезает — урон/звук/эффекты целы),
но блоки не разрушает. Это первое живое подтверждение `ServerExplosionMixin`
именно на артефакте 1.0.2.

## Прогон 4–5 — визер-роза: главный фикс 1.0.2

Фикстура: платформа `dirt` на y=99, зомби стоит в воздухе на y=100,
убийца — **`WitherBoss`** (в ваниле ветка `createWitherRose` достижима только при
`killer instanceof WitherBoss`; пиллагер/игрок её не запускают):

```
summon minecraft:wither 650 100 402 {PersistenceRequired:1b,Tags:["…w"]}
summon minecraft:zombie 642 100 402 {PersistenceRequired:1b,Tags:["…z"]}
damage @e[type=minecraft:zombie,tag=…z,limit=1] 100 minecraft:wither by @e[type=minecraft:wither,tag=…w,limit=1]
```

| Проверка | VANILLA, `mob_griefing=true` (`vanilla-rose.log`) | MOD 1.0.2 (`mod-1.0.2.log`) |
|---|---|---|
| блок `wither_rose` на месте смерти | **`V6_ROSE_BLOCK`** | **`M6_NO_ROSE_BLOCK`, `M7_NO_ROSE_BLOCK`** |
| предметы на земле | только `minecraft:rotten_flesh` | `minecraft:rotten_flesh` + **ровно один `minecraft:wither_rose`** |

(M6 — первый заход, M7 — чистый контрольный заход после `kill @e[type=item]`:
один зомби → один `wither_rose` + один `rotten_flesh`.)

Вывод: **фикс визер-розы подтверждён поведенчески**. Ваниль ставит блок и не даёт
предмета; мод не ставит блок и отдаёт предмет. Именно этот сценарий в 1.0.1
терял розу полностью (редирект `setBlockAndUpdate → false` при безусловном
`plantedWitherRose = true`).

## Ловушки, найденные по ходу (важно для будущих сценариев)

1. `gamerule mobGriefing true` в 26.4.1 — **`Incorrect argument for command`**;
   правильный id — `mob_griefing` (snake_case). Именно так в `scenario4.sh`.
2. **Камень не годится как мишень для крипера**: при `ExplosionRadius:3` блок с
   `blast_resistance 6.0` (stone) в ванили уцелел, а `dirt` (0.5) — разрушился.
   Проверка «камень цел» даёт PASS и в ванили, т.е. ничего не доказывает.
   Все фикстуры взрывов должны считать `dirt`/листву, как в `scenario4.sh`.
3. `damage … by @e[type=…,tag=…]`: если селектор не находит сущность, команда пишет
   `No entity was found` и урона не наносит — фикстура тихо не срабатывает.
   Тег убийцы нужно проверять до замера.
4. NBT-селектор с кавычками (`nbt={Item:{id:"…"}}`) ломается при передаче через
   `echo … > fifo` (экранирование). Надёжнее считать предметы через
   `execute as @e[type=item] run data get entity @s Item.id`.
5. `createWitherRose` достижим **только** с `WitherBoss`-убийцей; фикстура с
   пиллагером или `/kill` ничего не проверяет.

## Что по-прежнему НЕ проверено живьём

- `scenario4.sh` целиком (огонь/листва/эндермены/чешуйницы/TNT-редстоун) на 1.0.2.
- `scenario5.sh` v2: §A (клетка визера), §B (End Crystal — нужен Край),
  §C (лава у дерева), §D (блейз → файербол), §E (чешуйницы, счётчик сущностей).
- `HostileProjectileBlockMixin` + `TntBlock.onProjectileHit` — детерминированной
  фикстуры нет.
- `EatBlockGoalMixin` (овца/лиса ест траву) — класс загружен без ошибок, поведение
  не проверялось.
