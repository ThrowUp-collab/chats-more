# chats-more

Репозиторий-хранилище материалов пользователя. Всё, что относится к моду
**no-griefing** (Minecraft 26.4.1 / Fabric), собрано в [`no-griefing/`](no-griefing/).
Не-модовые архивы — в [`other/`](other/).

## Коротко о моду

`no-griefing` — Fabric-мод без Fabric API, ставится копированием JAR в `mods/`.
Не даёт враждебным мобам, огню, лаве, дракону и взрывам портить мир, сохраняя
урон, дроп и обычное поведение мирных мобов.

**Актуальная версия — 1.0.4**, JAR:
[`no-griefing/artifacts/no-griefing-1.0.4.jar`](no-griefing/artifacts/no-griefing-1.0.4.jar)
(SHA-256 `48a543c78b76a65a11cf640c5eb5b3a04f1f2536a6537af54c8d90dae9f87cf2`).
Собрана и проверена живыми A/B-прогонами на Minecraft 26.4.1 / JDK 25.

Что именно разрешено и запрещено, простыми словами —
[`no-griefing/docs/FIRE-AND-LAVA.md`](no-griefing/docs/FIRE-AND-LAVA.md) (огонь, лава, TNT)
и [`no-griefing/README.md`](no-griefing/README.md) (полная таблица).

В версии 1.0.4 `LavaFluidMixin` удалён: лава снова поджигает прилегающие горючие блоки
(как в ванили), но `FireBlockMixin` по-прежнему запрещает распространение огня и сжигание.

## Навигация

| Где | Что там |
|---|---|
| [`AGENTS.md`](AGENTS.md) | Точка входа для следующего агента: статус, порядок чтения, проверки без Java, чего не переделывать |
| [`no-griefing/`](no-griefing/) | Исходники, сборка (`build.gradle`, `gradlew`), `README.md`, `CHANGELOG.md` |
| [`no-griefing/docs/INDEX.md`](no-griefing/docs/INDEX.md) | Карта всей документации: что актуально, что историческое |
| [`no-griefing/docs/verification-2026-12-31-live.md`](no-griefing/docs/verification-2026-12-31-live.md) | Главный отчёт: таблицы «обычная игра против мода» по всем прогонам |
| [`no-griefing/tests/scenarios/README.md`](no-griefing/tests/scenarios/README.md) | Какие сценарии запускать, какие устарели, рецепт прогона |
| [`no-griefing/tests/logs/README.md`](no-griefing/tests/logs/README.md) | Карта сырых логов прогонов |
| [`no-griefing/artifacts/README.md`](no-griefing/artifacts/README.md) | Список JAR с контрольными суммами |
| [`no-griefing/chats/README.md`](no-griefing/chats/README.md) | Экспорты чатов Arena 1–9 (01 → 09), в которых делался мод |
| [`no-griefing/archive/`](no-griefing/archive/) | Исторические передачи, включая применённый архив из чата 7 `no-griefing-handoff-2026-12-31.zip` |
| [`other/README.md`](other/README.md) | Не-модовые архивы пользователя |

Экспорты чатов 6 и 7 раньше лежали в корне как `майн мод 6.json` / `майн мод 7.json`;
они перенесены в `no-griefing/chats/` (к чатам 1–5), дубликатов в корне больше нет.

## Быстрые проверки без Java

```bash
python3 no-griefing/tools/check_static.py        # ожидается OK: 19 mixins, version 1.0.4, MC 26.4.1
sha256sum no-griefing/artifacts/no-griefing-1.0.4.jar
```

Полная сборка (`./gradlew build` внутри `no-griefing/`) требует JDK 25 и доступа
к Maven Fabric/Mojang; подробности — [`no-griefing/tests/harness/README.md`](no-griefing/tests/harness/README.md).
