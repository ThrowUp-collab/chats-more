# chats-more

Репозиторий-хранилище материалов пользователя. Всё, что относится к моду
**no-griefing** (Minecraft 26.4.1 / Fabric), собрано в одной папке —
[`no-griefing/`](no-griefing/). Остальное — в [`other/`](other/).

## no-griefing/

Fabric-мод, который не даёт враждебным мобам, огню, лаве, дракону и взрывам портить мир,
сохраняя урон, дроп, старение огня и обычное поведение мирных мобов.
Текущая версия исходников и последний собранный и проверенный JAR — **1.0.3**
(`no-griefing/artifacts/no-griefing-1.0.3.jar`): грядку не вытаптывает никто,
огонь не распространяется, но догорает сам, TNT не поджигается случайным огнём
(свои огниво/рычаг/кнопка/ферма работают), дракон не ломает постройки.
Проверено живыми A/B-прогонами на Minecraft 26.4.1 / Fabric / JDK 25.
Архив передачи из чата 7 — `no-griefing-handoff-2026-12-31.zip`.

| Папка | Содержимое |
|---|---|
| `no-griefing/` (корень) | исходники мода (`src/`), сборка (`build.gradle`, `gradlew`), `README.md` — что мод делает, `CHANGELOG.md`, `tools/check_static.py`, `tools/parse_markers.py` |
| `no-griefing/docs/` | `HANDOFF.md` (история и итоги прогонов), `PLAN.md` (план добивки), `verification-2026-12-31-live.md` (таблицы «ваниль против мода»), `NEXT-AGENT-2026-12-31.md`, `audit-2026-12-31-chat6.md`, `no-griefing-precheck-minecraft-mod-4.md`, `mixin-audit-2026-12-31.md`, `reports/` |
| `no-griefing/tests/` | `scenarios/` — консольные A/B-сценарии (`scenario4.sh`–`scenario7.sh`, зонды `probe5*.sh`), `harness/` — стенд, `logs/` — логи прогонов 31.12.2026 |
| `no-griefing/artifacts/` | `no-griefing-1.0.3.jar` (актуальный), `1.0.2.jar`, `1.0.1.jar`, `workspace-1.0.0.zip` |
| `no-griefing/chats/` | экспорты чатов Arena 1–7, в которых мод разрабатывался (01-MINECRAFT-MOD.* → 07-майн-мод-7.json) |
| `no-griefing/archive/` | исторические файлы передачи от 31.12.2026 (патч, ранняя версия сценария, инструкция) |

Быстрый старт: `cd no-griefing && python3 tools/check_static.py` (проверки без Java);
сборка — `./gradlew build` на JDK 25; подробности — в `no-griefing/README.md`.

## other/

Не-модовые материалы:

| Папка | Содержимое |
|---|---|
| `other/arena-chats/` | архив экспорта чатов Arena от 2026-12-15 (100 чатов, `.json` + `.txt`, `INDEX.md`) |
| `other/llm-arena-benchmark-pages/` | сохранённые веб-страницы «LLM Arena: бенчмарк LLM моделей на русском языке» (4 копии с ресурсами) |
| `other/murino/` | `Мурино1.txt`, `Мурино2.txt` — HTML-страницы «Мурим ↔ Мурино» |
| `other/roleplay/` | `Ролеплей_Евангелион_оформленный.docx` |
