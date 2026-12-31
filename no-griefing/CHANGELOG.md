# Changelog — no-griefing

## 1.0.2 — 2026-12-31 (исходники; сборка и живой прогон — в следующей сессии с сетью)

Исправления по итогам pre-check и живого A/B-прогона 31.12.2026.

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

2. **Дракон: коллизия со стенами (`EnderDragonMixin`)** — найдено аудитом.
   Старый миксин редиректил `ServerLevel.removeBlock` в `checkWalls` и
   возвращал `false`. Блоки сохранялись, но `hitWall` оставался `false` —
   дракон вёл себя так, будто пролетает сквозь сплошную стену: не получал
   урон от столкновения и не учитывал стену в маневрах.
   Теперь, как и в случае с розой, подменяется чтение
   `GameRules.get(GameRules.MOB_GRIEFING)` → `false`: срабатывает ванильная
   ветка `hitWall = true; continue` (никакие блоки не удаляются, но дракон
   снова считает их стеной — идентично ванильному `mob_griefing=false`).

### Добавлено

- `tests/scenarios/scenario5.sh` — дискриминирующий A/B-сценарий для
  непокрытых ранее миксинов и фикса 1.0.2:
  - §A визер-роза (блок vs предмет), визер и кирпичная оболочка;
  - §B огонь от End Crystal (в свежем overworld — INVALID, см. комментарий в
    сценарии);
  - §C лава внутри деревянного «дома»;
  - §D враждебный файербол (блейз → голем, доски, TNT);
  - §E P0#8 пробуждение чешуйниц со счётчиком сущностей.
- `docs/mixin-audit-2026-12-31.md` — аудит всех 20 миксинов по декомпилу
  MC 26.4.1, выполненный без сборки.
- `tools/check_static.py` — проверяет наличие `scenario5.sh`.

### Изменено

- `gradle.properties`: `version=1.0.2`.
- Документация приведена в соответствие (README, HANDOFF, PLAN, CHANGELOG).

### Не проверено в этой сессии (нужна сеть)

- Сборка (`./gradlew build`, JDK 25) и сверка SHA нового JAR.
- Живые прогоны `scenario4.sh` и `scenario5.sh` в VANILLA → MOD.
- Единственный ожидаемый «недобор»: `EndCrystal`-огонь в свежем overworld
  ванилой не воспроизводится (нужен Край или overworld после дракона).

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
