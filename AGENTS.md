# AGENTS.md — точка входа для агента

Владелец не разбирается в моддинге и читает отчёт по-человечески, с примерами,
а не по коду. Это хранилище материалов; активная часть — мод **no-griefing**.

## Текущее состояние

- **Версия 1.0.3**, актуальный JAR: `no-griefing/artifacts/no-griefing-1.0.3.jar`,
  SHA-256 `3b5dc696855b64d3906014289049e4a182968356048dd8650b6d948a1a8d0bfd`.
- 20 миксинов, MC **26.4.1**, Fabric Loader **0.20.1**, Java **25**, без Fabric API.
- Собран и проверен живыми A/B-прогонами (`scenario4`–`scenario7`) 31.12.2026;
  результаты и сырые логи — `no-griefing/docs/verification-2026-12-31-live.md`,
  `no-griefing/tests/logs/live-2026-12-31/`.
- Экспорты всех семи чатов — `no-griefing/chats/01-* … 07-*`.
  Архив передачи из чата 7 (патчи уже применены) —
  `no-griefing/archive/no-griefing-handoff-2026-12-31.zip`.

## Порядок чтения при новой сессии

1. `no-griefing/README.md` — что мод делает и чего не делает.
2. `no-griefing/docs/FIRE-AND-LAVA.md` — поведение огня/лавы/TNT и открытые идеи.
3. `no-griefing/docs/NEXT-AGENT-2026-12-31.md` — что не покрыто живыми тестами.
4. `no-griefing/docs/verification-2026-12-31-live.md` — таблицы «ваниль против мода».
5. `no-griefing/CHANGELOG.md` — история версий; `no-griefing/docs/INDEX.md` — карта остальных
   (в основном исторических) документов.

## Проверки без Java

```bash
python3 no-griefing/tools/check_static.py
python3 no-griefing/tools/parse_markers.py no-griefing/tests/logs/live-2026-12-31/s7-mod2.log MOD
bash -n no-griefing/tests/scenarios/scenario7.sh
```

Если есть JDK 25 + сеть, рецепт живых прогонов — `no-griefing/tests/harness/README.md`.
**Не запускать Gradle одновременно с сервером** (2 CPU / 2 ГБ → watchdog server).

## Чего не переделывать заново

- Не объявлять «дракон — исправленный баг»: по байткоду 26.4.1 `EnderDragon.inWall`
  никто не читает, правка — приведение к ванильной семантике (`mob_griefing=false`).
- Не откатывать защиту грядки для игрока и выгорание огня: это прямые просьбы владельца.
- Не считать PASS, если в ванильном прогоне сработал `INVALID_VANILLA_*`.
- Не удалять `tests/scenarios/probe5*.sh` — доказательства, как находились слепые фикстуры.
- Не доверять старым строкам про чешуйниц в §4 отчёта без правки 31.12 (см. оговорку там).

## Открытые вопросы к владельцу

См. `no-griefing/docs/FIRE-AND-LAVA.md` §«Идеи и решения»: защита личных построек
от собственной лавы/огня и точное поведение поджога от лавы.
