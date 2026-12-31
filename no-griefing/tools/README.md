# Инструменты проверки (без Java)

## `check_static.py`

Согласованность исходников и конфигов без сборки: наличие 20 классов миксинов,
совпадение `no_griefing.mixins.json`, версии в `gradle.properties` и `fabric.mod.json`,
Java 25, наличие сценариев.

```bash
python3 no-griefing/tools/check_static.py
# OK: all static checks passed (20 mixins, version 1.0.3, MC 26.4.1)
```

## `parse_markers.py`

Извлекает таблицу `ИМЯ_ПРОВЕРКИ → число` из лога сервера по меткам `COUNT_<LABEL>_*`.
Поддерживает оба порядка вывода (`total has N [cnt]` до или после `COUNT_*`,
см. `tests/scenarios/scenario5.sh`).

```bash
python3 no-griefing/tools/parse_markers.py \
  no-griefing/tests/logs/live-2026-12-31/s7-mod2.log MOD
```
