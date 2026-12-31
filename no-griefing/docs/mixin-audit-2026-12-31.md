# Аудит 20 миксинов по декомпилу MC 26.4.1 — без сборки (31.12.2026)

**Обновлено 31.12.2026 (вечер, аудит чата 6, `docs/audit-2026-12-31-chat6.md`).**
Первичный аудит делался без Java по сниппетам декомпила (`chats/01-MINECRAFT-MOD.json`,
`chats/05-майн-мод-5.json`) и выдержкам `javap` из сессии 31.12. Потом он был
**перепроверен по настоящему `server-26.4.1.jar`** (деобфусцированный jar Mojang,
JDK 25, `javap -p -c` + скан constant pool всех 19 142 классов), а исходники 1.0.2
скомпилированы `javac --release 25` против этого jar — 0 ошибок. Две записи
таблицы пришлось поправить: см. пометки **[ИСПРАВЛЕНО АУДИТОМ] ниже (строка 12 —
«баг дракона» оказался не багом; строка 17 — подтверждён.

Обозначения: **OK** — цель/семантика совпадает; **FIX** — исправлено в 1.0.2;
**N/A** — в ванили сценарий недостижим; **TODO** — оставлено на живую проверку.

| # | Миксин | Цель (класс:метод, 26.4.1) | Перехват | Проверка по декомпилу | Итог |
|---|---|---|---|---|---|
| 1 | `ServerExplosionMixin` | `ServerExplosion.interactWithBlocks(List)` / `createFire(List)` | `@Inject HEAD cancel` для hostile `source` | `explode()` = `hurtEntities → interactWithBlocks → createFire`; отменяются только блоковые фазы, урон остаётся | OK; A/B сценарий 4 (криппер/заряд. 169→169, HP голема бит-в-бит) |
| 2 | `LevelMixin` | `Level.destroyBlock(BlockPos,boolean,Entity,int)` | `@Inject HEAD cancel` только если `breaker` hostile | Единственный общий перехват; без него `Ravager`/`WitherBoss`/фармлэнд шли бы мимо. Все ванильные вызовы с не-hostile `breaker` (игрок, житель, овца) не затрагиваются | OK |
| 3 | `FarmlandBlockMixin` | `FarmlandBlock.turnToBaseBlock(Entity,…)` | `@Inject HEAD cancel` если `entity` hostile | Естественное высыхание пашни (`randomTick`→`turnToBaseBlock(null,…)`) не затрагивается (`entity == null` → не hostile) | OK |
| 4 | `CampfireBlockMixin` | `CampfireBlock.onProjectileHit(…,Projectile,…)` | `@Inject HEAD cancel` если projectile hostile | Игрок/огненный заряд — не hostile, остаются как в ванили | OK |
| 5 | `EatBlockGoalMixin` | `EatBlockGoal.tick()` → `destroyBlock` / `setBlock` | `@Redirect` при hostile `mob` | В MC 26.4.1 `EatBlockGoal` используется только овцой (мирная); миксин безвреден и срабатывает только для кастомных hostile-мобов | **N/A** в ванили (подтверждено байткодом, msg 7) |
| 6 | `EndermanTakeBlockGoalMixin` | `Enderman$EndermanTakeBlockGoal.canUse()` | `@Inject HEAD cancel` безусловно | В 26.4.1 у `canUse` нет проверки злости — блоки таскает именно спокойный эндермен; безусловный cancel корректен | OK; A/B сценарий 4 (56→56 vs 56→49) |
| 7 | `EndermanLeaveBlockGoalMixin` | `Enderman$EndermanLeaveBlockGoal.canUse()` | `@Inject HEAD cancel` безусловно | Ролл 1/1000 за тик на носителя (байткод); `canUse=false` не мешает остальным goal | OK; A/B сценарий 4 (0→0 vs 0→7) |
| 8 | `BreakDoorGoalMixin` | `DoorInteractGoal.canUse()` (+ `instanceof BreakDoorGoal`) | `@Inject HEAD cancel` только для hostile `BreakDoorGoal` | `OpenDoorGoal` наследует тот же `canUse`, но `instanceof` отсекает — двери открываются | OK (живого теста нет — TODO) |
| 9 | `RemoveBlockGoalMixin` | `RemoveBlockGoal.canUse()` | `@Inject HEAD cancel` если `removerMob` hostile | Ваниль: зомби ломает яйца черепах; `canUse=false` отключает только это | OK (TODO живой тест) |
| 10 | `RavagerMixin` | `Ravager.aiStep()` → `ServerLevel.destroyBlock` | `@Redirect` при hostile `entity` | Разоритель ломает только листву/урожай этим вызовом; атаки идут мимо | OK (TODO живой тест) |
| 11 | `WitherBossMixin` | `WitherBoss.customServerAiStep` → `destroyBlock` | `@Redirect` при hostile `entity` | Единственный `destroyBlock` в методе — в блоке `destroyBlocksTick == 0 && MOB_GRIEFING`; атаки/головы не трогаются | OK; новый тест — сценарий 5, §A |
| 12 | `EnderDragonMixin` | `EnderDragon.checkWalls(ServerLevel,AABB)` | 1.0.1: `@Redirect removeBlock`; **1.0.2: `@Redirect GameRules.get(MOB_GRIEFING)` → false** | **[ИСПРАВЛЕНО АУДИТОМ]** В ванили при `MOB_GRIEFING=false` та же ветка `hitWall=true; continue` — новый редирект воспроизводит `mob_griefing=false` целиком. **Но «багом» это не было**: `checkWalls` возвращает boolean, который складывается в `EnderDragon.inWall`, а поле `inWall` в 26.4.1 **никто не читает** (скан constant pool `server-26.4.1.jar` + `client.jar`: единственная ссылка — запись внутри самого `EnderDragon`). В 1.0.1 блоки тоже не ломались, отличие было только в отсутствии `levelEvent(2008)` (частицы/звук). Ни «урона от столкновения», ни «обхода препятствия» от `inWall` не зависит | **OK (не FIX)**: правка 1.0.2 = приведение к ванильной семантике, не исправление бага |
| 13 | `SmallFireballMixin` | `SmallFireball.onHitBlock` → `setBlockAndUpdate` | `@Redirect` при hostile `self` | Владелец-игрок не hostile → огонь ставится как в ванили | OK; новый тест — сценарий 5, §D |
| 14 | `FireBlockMixin` | `FireBlock.checkBurnOut` (cancel) + `FireBlock.tick` → `setBlockAndUpdate` | `@Inject HEAD cancel` / `@Redirect` → false | Старение огня идёт через `Level.setBlock(pos, state, 260)`, редирект его не видит → огонь стареет и гаснет; отменяются сжигание соседей и поджог TNT от огня | OK; A/B сценарий 4 (probe AGE5/10/15; TNT+огонь 48→48) |
| 15 | `LavaFluidMixin` | `LavaFluid.randomTick` | `@Inject HEAD cancel` | Тело метода целиком = постановка огня у горючих соседей (2 ветки); `spreadTo` (вода→камень/обсидиан) не тронут | OK; новый тест — сценарий 5, §C |
| 16 | `HostileProjectileBlockMixin` | `TntBlock`, `DecoratedPotBlock`, `ChorusFlowerBlock`, `SpeleothemBlock` → `onProjectileHit` | `@Inject HEAD cancel` если projectile hostile | В 26.4.1 `onProjectileHit` есть у всех 4 классов; игрок не hostile | OK; TNT от файербола — сценарий 5, §D |
| 17 | `LivingEntityMixin` | `LivingEntity.createWitherRose(LivingEntity)` | 1.0.1: `@Redirect setBlockAndUpdate`; **1.0.2: `@Redirect GameRules.get(MOB_GRIEFING)` → false для hostile killer** | Байткод: флаг `plantedWitherRose` ставится безусловно после `setBlockAndUpdate` (возврат игнорируется) → старая версия не ставила блок И не давала дроп: роза исчезала. Редирект геймрула пропускает ветку целиком → блока нет, `planted=false`, предмет выпадает (ровно ванильное `mob_griefing=false`) | **FIX (1.0.2)**; тест — сценарий 5, §A |
| 18 | `EndCrystalMixin` | `EndCrystal.tick` → `ServerLevel.setBlockAndUpdate` | `@Redirect` при hostile `this` | Декомпил: огонь ставится только при `getDragonFight() != null` и воздухе над кристаллом; возврат игнорируется | OK; тест — сценарий 5, §B (N/A в свежем overworld) |
| 19 | `SilverfishMergeWithStoneGoalMixin` | `Silverfish$SilverfishMergeWithStoneGoal.canUse` → `GameRules.get` | `@Redirect` только на `MOB_GRIEFING` → FALSE | Остальные геймрулы читаются как есть; `super.canUse()` (прогулка) сохраняется → моб не заморожен | OK; A/B сценарий 4 (infested 0→0 vs 0→6) |
| 20 | `SilverfishWakeUpFriendsGoalMixin` | `Silverfish$SilverfishWakeUpFriendsGoal.tick` → `destroyBlock` / `setBlockAndUpdate` | `@Redirect` оба → false при hostile | Ветки взаимоисключающие (по `MOB_GRIEFING`); явного спавна после них нет — спавн побочный эффект `destroyBlock` infested-блока. Тест P0#8 со счётчиком сущностей — сценарий 5, §E | OK; тест добавлен (пока INVALID, см. §E) |

## Что этот аудит НЕ доказывает

- Сборку и загрузку миксинов — нужен JDK 25 + `./gradlew build` (сессия с сетью).
- Поведение в игре — нужны прогоны `scenario4.sh` (1.0.2) и новый `scenario5.sh`
  на VANILLA → MOD.
- Для `EndCrystal`-огня в свежем overworld сценарий 5 §B будет **INVALID**
  (ваниль тоже ничего не поставит) — тест нужно гонять в Измерении Края или
  в overworld после убийства дракона.
- Секция 5 §E (пробуждение чешуйниц) требует урона по чешуйницам, иначе
  таймер `lookForFriends` не уменьшается; в сценарии есть `damage`, но это
  тоже предстоит проверить на живом прогоне.
