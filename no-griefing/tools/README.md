# Инструменты проверки (без Java и без Minecraft)

Все четыре скрипта запускаются из корня репозитория или из `no-griefing/`
и не требуют JDK, сети или сервера. Их задача — ловить расхождения, которые
человек, читающий отчёт, не увидит: устаревшую версию, старое число миксинов после
удаления одного, JAR, забытый после правки исходников, чат без записи в индексе.

| Скрипт | Что проверяет |
|---|---|
| `check_static.py` | согласованность исходников и конфигов: файлы миксинов ↔ `no_griefing.mixins.json`, `fabric.mod.json`, версии, Java 25, наличие сценариев |
| `check_artifact.py` | **собранный JAR против исходников**: `fabric.mod.json` с раскрытым `${version}`, байт-в-байт `no_griefing.mixins.json`, ровно один класс на миксин + `NoGriefing` (без остатков вроде `LavaFluidMixin`), SHA-256 всех JAR против `artifacts/README.md` |
| `check_docs.py` | согласованность документации: экспорты чатов ↔ `chats/README.md`, документы ↔ `docs/INDEX.md`, текущая версия и SHA-256 в «статусных» документах, число миксинов в утверждениях о текущей версии |
| `check_links.py` | относительные Markdown-ссылки в документации ведут на существующие файлы |
| `parse_markers.py` | сводка «маркер → число» из лога сервера: `COUNT_<LABEL>_<NAME>` (scenario4–6) и `MARK_<NAME>` (scenario7, прогоны 1.0.4) |

## Быстрый прогон

```bash
python3 no-griefing/tools/check_static.py     # OK: all static checks passed (19 mixins, version 1.0.4, MC 26.4.1)
python3 no-griefing/tools/check_artifact.py   # OK: artifacts match the sources (…, 20 classes, 4 checksums verified)
python3 no-griefing/tools/check_docs.py       # OK: docs consistent (version 1.0.4, 19 mixins, 11 chat exports)
python3 no-griefing/tools/check_links.py      # OK: every relative Markdown link resolves
```

Первый скрипт — про то, что исходники не противоречат друг другу; второй — про то,
что владельцу не отдают старый JAR; третий и четвёртый — про то, что документы не
разошлись с файлами. Если что-то из этого «FAIL», мод ставить рано: сначала
привести в согласие.

## `parse_markers.py`

```bash
# scenario4–6: COUNT_<LABEL>_<NAME>, label = VANILLA или MOD
python3 no-griefing/tools/parse_markers.py \
  no-griefing/tests/logs/live-2026-12-31/s5v3-mod.log MOD

# scenario7 и прогоны 1.0.4 (лава/огонь): MARK_<NAME>, label не важен, можно ALL
python3 no-griefing/tools/parse_markers.py \
  no-griefing/tests/logs/live-2027-01-01/MOD104.log MOD
```

Маркеры `MARK_*` печатаются только при выполненном условии, поэтому у них часто
нет числа — тогда в таблице стоит `да` (метка есть). Если рядом есть
`total has N [cnt]`, печатается число.

## Чего эти скрипты не заменяют

Они не запускают игру. Поведение миксинов подтверждается только живыми
A/B-прогонами на сервере 26.4.1 (рецепт — `../tests/harness/README.md`),
а сама сборка — только `./gradlew build` на JDK 25 с доступом к Maven
Fabric/Mojang. Что именно ещё не покрыто живыми тестами —
`../docs/NEXT-AGENT-2026-12-31.md`.
