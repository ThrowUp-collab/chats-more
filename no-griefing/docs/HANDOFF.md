# Передача следующему агенту — no-griefing (Minecraft 26.4.1 / Fabric)

> **Обновление 31.12.2026 — этот документ частично устарел.** JDK 25 ставился,
> 1.0.1 **собрана**, аудит по байткоду и **живой A/B-прогон VANILLA → MOD**
> выполнены (итоги — в разделе «2026-12-31 — Фазы 0–2 выполнены локально»
> внизу этого файла; ранний отчёт 30.12 — `docs/reports/no-griefing-check-report.md`;
> план — `docs/PLAN.md`; логи — `tests/logs/`). Текст ниже сохранён как
> история исходного ревью 1.0.0→1.0.1; утверждения вида «1.0.1 не собрана»
> в нём больше не верны.

## Контекст

Исходная задача пользователя (из экспорта `chats/01-MINECRAFT-MOD.txt` / `chats/01-MINECRAFT-MOD.json`, чат Arena `01a2c5f8-3199-728f-9060-df76499882ac`, 30.12.2026, 20 сообщений):

- Мод для **Minecraft Java 26.4.1 + Fabric**, чтобы эндермены не воровали блоки, криперы не взрывали (или хотя бы блоки выпадали), **без `/gamerule` и команд**, с сохранением атак и урона, с сохранением обычного поведения мирных/нейтральных мобов.
- Уточнение: «ограничить только всех злых мобов» → в чате выбрано `no_griefing` (не портить мир, урон оставить).
- Финальное уточнение (сообщение 17): **«любой огонь из любых источников»** — чтобы ни огонь, ни лава, ни камин не сжигали лес/дом.
- Требование из сообщения 11, **не выполненное в финале чата**: написать полный список «для мирных и для агрессивных: что происходит, а что под запретом».

В чате агент написал собственный Fabric-мод `no-griefing` (21 миксин, Java 25), собрал `no-griefing-1.0.0.jar` (SHA-256 `f6a06135a0b9156c2b7dfbe65bb3b4b0103f786ecb2836fbd85efb507c4c5def`), прогнал набор серверных A/B-тестов и отдал JAR. Готовый JAR 1.0.0 лежит внутри `artifacts/workspace-1.0.0.zip` (`no-griefing-1.0.0.jar`, исходники в `no-griefing/` внутри архива).

## Ревью и что уже исправлено в этой ветке

Папка `no-griefing/` в корне репозитория — **восстановленные из `chats/01-MINECRAFT-MOD.json` финальные исходники 1.0.0 + патчи версии 1.0.1**. Полный список разрешённого/запрещённого см. в `README.md` (корень папки).

Исправления относительно 1.0.0:

1. **Критично — эндермены.** `EndermanTakeBlockGoalMixin` / `EndermanLeaveBlockGoalMixin` проверяли `NoGriefing.isHostile(enderman)`, который возвращает `false` для спокойного `NeutralMob`. В декомпилированном `EndermanTakeBlockGoal.canUse()` (листинг в JSON, сообщение 12) проверки злости нет → **спокойные эндермены по-прежнему воровали блоки**, т.е. главная цель не была достигнута. Теперь оба goal отключаются безусловно для всех эндерменов.
2. **`SilverfishMergeWithStoneGoalMixin`.** Вместо безусловного `return false` на `GameRules.get` теперь подменяется только `GameRules.MOB_GRIEFING`; остальные правила читаются обычно, сохраняется `super.canUse()` (прогулка чешуйницы — HEAD-cancel заморозил бы моба).
3. **Удалён `AbstractThrownPotionMixin`** (запрещал враждебным зельям тушить огонь; при «любой огонь не жжёт» бесполезно, тестов на него не было) и из `no_griefing.mixins.json` → осталось **20 миксинов**.
4. **Удалён мёртвый `EndermanGoalsMixin.java`** (не был в `no_griefing.mixins.json`, остаток от InvalidMixin в сообщении 16).
5. Обновлены `fabric.mod.json` (описание), `gradle.properties` (`version=1.0.1`), добавлены `README.md`, `HANDOFF.md` и gradle-wrapper из `artifacts/workspace-1.0.0.zip`.

**Решение по TNT (вариант А, согласовано с пользователем):** оставить как есть и задокументировать. Огниво/огненный заряд **напрямую по блоку TNT** (`TntBlock.prime` через `onCaughtFire`), рычаг/редстоун (`hasNeighborSignal`) и цепочка от взрыва игрока работают; **поджигание TNT огнём рядом** (`FireBlock.checkBurnOut`/spread) и враждебным снарядом запрещено — так случайный огонь не подорвёт дом или TNT-«пушку» пользователя.

## Что нужно сделать следующему агенту

### 1. Среда и сборка

**[УСТАРЕЛО: среда с сетью и JDK 25 нашлась — 1.0.2 собрана `./gradlew build` и проверена живьём 31.12.2026, см. раздел в конце файла и `docs/verification-2026-12-31-live.md`.]** В песочнице, где делалось ревью, **нет `java` и нет доступа к maven.fabricmc.net** — поэтому 1.0.1 **не собрана и не проверена в игре**. Для сборки нужна среда с:
- **JDK 25** (в чате агент ставил JDK 25 во временный `.cache/jdk25`);
- интернетом к `maven.fabricmc.net`, Maven Central, `services.gradle.org` и загрузке Minecraft 26.4.1 / Fabric Loader 0.20.1;
- **Fabric Loom 1.19-SNAPSHOT** (уже в `build.gradle`), Gradle **9.9.3** (wrapper уже в `no-griefing/gradle/wrapper/`).

Команда:
```bash
cd no-griefing && ./gradlew build
# результат: build/libs/no-griefing-1.0.1.jar
```
Скопировать JAR в обычный путь воркспейса (например `no-griefing-1.0.1.jar`) и открыть через `present_file`, иначе build/out-директории не сохраняются для пользователя (в чате была именно такая ошибка `present_file`).

### 2. Обязательные проверки после сборки (новое в 1.0.1)

- **Спокойный эндермен** (без провокации) рядом с блоком из `ENDERMAN_HOLDABLE`: с модом блок остаётся на месте, без мода исчезает. То же для установки held-блока. Это главный регрессионный тест.
- **Чешуйница** рядом с обычным камнем: не превращает камень в `infested_stone`, но продолжает обычную прогулку (`RandomStrollGoal`); при ударе не ломает соседние заражённые блоки.
- **TNT**: огниво по блоку и рычаг подрывают; огонь, зажжённый рядом, TNT **не** поджигает.
- Повторить все 8 маркеров финальной валидации из чата: `AB_RESULT enabled/disabled`, `FARMLAND_AB_RESULT enabled/disabled`, `DAMAGE_RESULT`, `NEUTRAL_RESULT`, `HOSTILE_FIRE_RESULT`, `PLAYER_CONTROL_RESULT`; проверить `latest.log` на `ERROR|Exception|InvalidMixin|Serialization|Crash|Failed to|Can't keep up|lag` и `cmp`/`sha256sum` собранного и загруженного JAR.

### 3. Как устроена тестовая среда из чата (полезно, чтобы не наступать на те же грабли)

Все скрипты и сервер были в `/home/user/.cache/` прошлой песочницы — **их там уже нет**, но рецепты в логах инструментов JSON:
- Выделенный сервер `fabric-server-launch.jar` 26.4.1 + Fabric Loader 0.20.1, `RCON` на `0.0.0.0:25575`, офлайн-режим, `force-load` 16 чанков `[0,0]..[3,3]` (координаты вне force-load тиков не идут).
- Для fire A/B выставлялся `gamerule fire_spread_radius_around_player -1`; фикстуры: листва на камне, короткая трава **на земле** (на камне она при neighbour-update превращается в air — была ложная «дыра»), доски/брёвна, явный `NO_FIRE` control и маркер-идентичность (`NG_QUERY_MARKER` armor_stand).
- Для подключения тестового игрока (`TestPlayer`) к протоколу 779: `select_known_packs` сдвинут на packet ID `0x0f`, локально отключалась compression; лучше не повторять, если достаточно ownerless/golem/cow control'ов.
- Ложные «провалы» в чате, которых не нужно переоткрывать: радиус 1 для LargeFireball слишком мал (нужен 3), пустой `z=70` вне чанков, NBT-дубль ключа `ANGRY_AT` от тестового скрипта (восстанавливать чистый бэкап мира), гаст не наследует `Monster` (классификация по `Enemy`).
- Лава: `LavaFluid.randomTick` заглушён, но `spreadTo` (вода → камень/обсидиан) **не** тронут; молния (`LightningBolt.spawnFire`) может поставить блок `FIRE` напрямую, но он не распространяется и ничего не сжигает. Оба факта нужно честно проговорить пользователю, если всплывёт тема.

### 4. Общение с пользователем

- Пользователь по-русски, хочет коротко и по делу; уже согласовал план правок и вариант А по TNT.
- Если будет просить «список мирных/агрессивных» — он уже готов в `no-griefing/README.md` (актуальный — в `README.md`).
- Отчёт о сборке должен честно разделять: что проверено в прошлой сессии (1.0.0), что исправлено в 1.0.1, что проверено теперь. Не заявлять «всё PASS» без реального прогона.
- Экспорты чатов перенесены в `chats/` (01-MINECRAFT-MOD.*, 02-…, 03-…, 04-…, 05-…); в PR они не входили.

## 2026-12-31 — Фазы 0–2 выполнены локально (без пуша/PR)

Серверный харнес поднят в песочнице (Fabric server 26.4.1 через fabric-installer 2.0.1, Temurin JDK 25, stdin по FIFO, свежий мир на запуск). `tests/scenarios/scenario4.sh` переписан под 26.4.1 и прогнан VANILLA → MOD (текущая версия сценария — `tests/scenarios/scenario4.sh`; ранняя, до фиксов харнеса, — `archive/handoff-2026-12-31/scenario4-pre-26.4.1-FIXES.sh`).

Критичные ловушки харнеса 26.4.1 (все проверены вживую и байткодом):
- `doFireTick`/`doDaylightCycle` удалены; gamerule id — snake_case (`mob_griefing`, `random_tick_speed`). Заморозка ночи: `time set midnight` + `time pause`.
- ОГОНЬ: `fire_spread_radius_around_player` (default 128). Без игроков в радиусе `FireBlock.tick()` сразу делает return (`canSpreadFireAround=false`): огонь не стареет, не распространяется, TNT не поджигает. Фикс: `gamerule fire_spread_radius_around_player -1`. Именно это маскировалось под «невалидные фикстуры» в scenario2/3.
- Селекторы: `x/y/z` + `distance=` с консоли не матчат никого (distance меряется от исполнителя); `data get entity` требует `limit=1`. Использовать `tag=`+`limit=1`.
- NBT эндермена: ключ `carriedBlockState` (BlockState-codec; работает строковая форма `"minecraft:stone"`, map-форма — ключ `id`). Старый `carriedBlock:{Name:...}` молча игнорируется.
- Сущности тикают только в forceload-чанках (иначе мобы «заморожены»). `EndermanLeaveBlockGoal`: ролл 1/1000 за тик на носителя + эндермены телепортируются прочь — нужны много носителей, частые tp-ресеты по разным точкам и пол без пустоты.

Результаты A/B (scenario4, свежий мир, seed 424242; полные логи — `tests/logs/vanilla-run3.log`, `tests/logs/mod-run.log`):
- Ваниль: все положительные контроли сработали (probe AGE15+STILL_PRESENT; creeper 169→145; charged 169→7; golem HP 100→89.67; leaves 49→20; take 56→49 + carriedBlockState=grass_block; leave 0→7 obsidian; infested 0→6; TNT+fire GONE/48→8; TNT+redstone 49→3).
- Мод 1.0.1: пробы сохранены (probe AGE5/10/15+STILL_PRESENT; golem HP 100→89.666664f — бит-в-бит как ваниль; TNT+redstone 49→7), все гриферские эффекты = 0 (creeper/charged 169→169; leaves 49→49; take 56→56 и carried пуст; leave 0→0; infested 0→0; TNT+fire REMAINS/48→48 — вариант A работает). Ошибок миксинов/декода в логе нет.

Гипотезы PLAN 1a/1b окончательно опровергнуты (старение огня в моде работает — проба в MOD зелёная; дубля чешуйниц при пробуждении нет).

Осталось на 1.0.2 (из precheck-отчёта) — **исправлено в 1.0.2 вечером 31.12.2026, см. раздел ниже**: баг wither-rose (`createWitherRose` ставит plantedWitherRose=true даже когда редирект мода не дал поставить блок: роза не появляется и предмет не выпадает при hostile-убийце) и прочие пункты списка.

## 2026-12-31 — папка приведена в порядок

Все материалы моду собраны в `no-griefing/`; экспорты чатов Arena 1–5 — в `chats/` (01-MINECRAFT-MOD.*, 02-майнкрафт-мод-2.json, 03-майн-мод-3.json, 04-майн-мод-4.json, 05-майн-мод-5.json); отчёты и планы — в `docs/`; сценарии, стенд и логи — в `tests/`; JAR и `workspace-1.0.0.zip` — в `artifacts/`; патч-передача и ранний scenario4 — в `archive/handoff-2026-12-31/`. Каноническая версия `scenario4.sh` теперь одна — `tests/scenarios/scenario4.sh` (протестированная в MC 26.4.1), путь в `tools/check_static.py` обновлён. Не-модовые материалы (архив чатов 2026-12-15, сохранённые страницы бенчмарка, «Мурино», ролеплей .docx) вынесены в `other/` в корне репозитория.

## 2026-12-31 (вечер) — 1.0.2: фиксы + сценарий 5 + аудит (без сборки)

В этой сессии не было ни JDK 25, ни доступа к Maven/Mojang (сеть только GitHub/pypi),
поэтому **сборка и живые прогоны не выполнялись** — сделано всё, что можно без них:

- **`LivingEntityMixin` (визер-роза) — исправлен баг 1.0.1.** Старый редирект
  `setBlockAndUpdate → false` оставлял `plantedWitherRose=true` (флаг ставится
  безусловно) → блок не ставился И предмет не выпадал. Теперь редирект
  `GameRules.get(MOB_GRIEFING) → false` для hostile killer: ванильная ветка
  пропускается целиком, роза выпадает предметом.
- **`EnderDragonMixin` — приведение к ванильной семантике (НЕ фикс бага).**
  Изначальная формулировка («потерян `hitWall` → нет урона от столкновения и обхода
  стены») **опровергнута аудитом вечера 31.12**: `checkWalls` возвращает boolean,
  он пишется в `EnderDragon.inWall`, а поле `inWall` в 26.4.1 никто не читает
  (скан всех классов `server.jar` и `client.jar` — единственная ссылка на запись
  внутри самого `EnderDragon`). В 1.0.1 блоки и так не ломались; отличие было только
  в отсутствии `levelEvent(2008)`. Редирект `GameRules.get(MOB_GRIEFING) → false`
  оставлен, потому что он чище воспроизводит ванильный `mob_griefing=false`
  (ветка `hitWall = true; continue`), но это не «исправление».
- **`tests/scenarios/scenario5.sh`** — новый A/B-сценарий: §A визер-роза + визер,
  §B End Crystal (в свежем overworld INVALID by design), §C лава в деревянном
  доме, §D враждебный файербол, §E P0#8 чешуйницы со счётчиком сущностей.
  Сценарий написан, но **не запускался**.
- **`docs/mixin-audit-2026-12-31.md`** — аудит всех 20 миксинов по декомпилу
  (без сборки), таблица «цель → перехват → вердикт».
- `gradle.properties` → `version=1.0.2`; добавлен `CHANGELOG.md`;
  `tools/check_static.py` проверяет и `scenario5.sh`.

Что проверить первым делом в сессии с сетью:
1. `curl -L https://api.adoptium.net/v3/binary/latest/25/ga/linux/x64/jdk/hotspot/normal/eclipse` → JDK 25, затем `./gradlew build` (ожидается `build/libs/no-griefing-1.0.2.jar`).
2. Поднять Fabric 26.4.1 сервер (рецепт в `tests/harness/README.md`) и прогнать
   `scenario4.sh` VANILLA → MOD (регрессия) и `scenario5.sh` VANILLA → MOD.
3. В `scenario5.sh` §E чешуйницы: если в VANILLA счётчик сущностей не вырос —
   секция INVALID (нужен удар по чешуйницам или игрок); §B гонять в Краю или
   после дракона, иначе INVALID.

## 2026-12-31 (вечер) — аудит чата 6 + сборка 1.0.2 + переделка scenario5 (v2)

Сессия шла в песочнице **с полным интернетом** (в отличие от сессии, записанной в
`chats/06-майн-мод-6.json`), поэтому впервые удалось проверить утверждения не по
сниппетам, а по настоящим артефактам.

**Что проверено (и чем):**
- Скачан официальный `server.jar` для 26.4.1 (Mojang, деобфусцированный), поставлен
  Temurin JDK 25, прогнан `javap -p -c` по всем целевым классам.
- Исходники 1.0.2 **скомпилированы** `javac --release 25` против реального
  `server-26.4.1.jar` + `fabric-loader 0.20.1` + `sponge-mixin 0.17.5` — 0 ошибок.
- Проверены все 20 миксинов: классы, методы и **точные дескрипторы** `INVOKE`
  существуют; `compatibilityLevel: JAVA_25` поддерживается.
- Просканированы constant pool всех 19 142 классов (`server.jar` + `client.jar`)
  на ссылки на конкретные поля — так и нашлось, что `EnderDragon.inWall` мёртв.
- Подтверждены байткодом: баг визер-розы; `ServerLevel.canSpreadFireAround`
  (`-1` = тикать всегда); `FireBlock.tick` (старение через `setBlock(...,260)`);
  `LavaFluid.randomTick` = только поджог; `EndCrystal.tick` требует `getDragonFight()`;
  `WitherBoss.hurtServer` армит `destroyBlocksTick` **после** проверки неуязвимости;
  `/summon`-визер без спавн-неуязвимости (`makeInvulnerable()` зовёт только
  `WitherSkullBlock`); `always_triggers_silverfish` = только `magic`;
  `LavaFluid.getSlopeFindDistance` = 2 в overworld; блейз не имеет `IronGolem`
  в целях, но имеет `HurtByTargetGoal`.

**Исправлено в репозитории:**
- `scenario5.sh` → **v2**: §A (визер без `Invulnerable`, кирпичная клетка 1x1 = его
  зона разрушения), §B (скип в overworld), §C (лава вплотную к стене), §D (блейз
  берёт цель через `HurtByTargetGoal`; TNT/доски — «наблюдение»), §E (урон
  `minecraft:magic`), плюс автоматические `INVALID_VANILLA_*` в ванильном прогоне.
- Тексты про дракона в `README.md`, `CHANGELOG.md`, `docs/mixin-audit-2026-12-31.md`
  приведены в соответствие с байткодом.
- Добавлен `docs/audit-2026-12-31-chat6.md` — полный аудит экспорта чата 6.

**Сборка:** `./gradlew build` (Gradle 9.9.3, Loom 1.19.7, JDK 25) — `BUILD SUCCESSFUL
in 6m 3s`; `build/libs/no-griefing-1.0.2.jar` → `artifacts/no-griefing-1.0.2.jar`,
SHA-256 `8372f4714a57aa2e7bdde7658685f687d1bb4125d05119aef7a0d581988c8d44`.

**Живой прогон 1.0.2 (тот же вечер, Fabric 26.4.1 / JDK 25 / flat seed 424242):**
отчёт — `docs/verification-2026-12-31-live.md`, логи — `tests/logs/smoke-2026-12-31/`.
Коротко:
1. Загрузка: `Loading 5 mods … no_griefing 1.0.2`; все 20 целевых классов прогнаны
   через `/summon`/`/setblock` — ни одного `Mixin apply failed`, ни одного исключения.
2. Крипер на `dirt`: VANILLA `T3_DIRT_CENTER_BROKEN` vs MOD `M3_DIRT_CENTER_INTACT`
   (сущность исчезает в обоих — взрыв цел, блоки нет).
3. Визер-роза: VANILLA (`mob_griefing=true`) `V6_ROSE_BLOCK`; MOD `M*_NO_ROSE_BLOCK`
   + ровно один предмет `minecraft:wither_rose`. **Главный фикс 1.0.2 подтверждён в игре.**
4. Ловушки стенда: геймрул `mob_griefing` (snake_case); камень не годится как мишень
   для крипера (`blast_resistance 6.0` выживает и в ванили); `createWitherRose`
   достижим только с `WitherBoss`-убийцей; `damage … by <пустой селектор>` тихо не
   наносит урона; предметы считать через `data get entity @s Item.id`.

**Следующие шаги (по порядку):**
1. Живой прогон `scenario4.sh` VANILLA → MOD на 1.0.2 (регрессия) — ожидается
   та же картина, что у 1.0.1.
2. Живой прогон `scenario5.sh` (v2) VANILLA → MOD. Если в ванильном прогоне
   появился `INVALID_VANILLA_*` — секция считается непокрытой, а не «PASS».
3. Отдельный End-прогон для `EndCrystalMixin` (§B).
4. Детерминированная фикстура для `TntBlock.onProjectileHit` (вражеский снаряд
   прямо в TNT) — пока не покрыто.
