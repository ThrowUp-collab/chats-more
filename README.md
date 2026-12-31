# chats-more

Репозиторий-хранилище материалов пользователя. Всё, что относится к моду
**no-griefing** (Minecraft 26.4.1 / Fabric), собрано в одной папке —
[`no-griefing/`](no-griefing/). Остальное — в [`other/`](other/).

## no-griefing/

Fabric-мод, который не даёт враждебным мобам, огню, лаве и взрывам портить мир,
сохраняя урон, дроп, старение огня и обычное поведение мирных мобов.
Текущая версия исходников — **1.0.2** (фиксы визер-розы и коллизии дракона, новый сценарий `scenario5.sh`);
последний собранный и проверенный JAR — 1.0.1 (`no-griefing/artifacts/no-griefing-1.0.1.jar`).
Сборка 1.0.2 требует JDK 25 и доступа к Maven/Mojang — это следующая сессия с сетью.

| Папка | Содержимое |
|---|---|
| `no-griefing/` (корень) | исходники мода (`src/`), сборка (`build.gradle`, `gradlew`), `README.md` — что мод делает, `CHANGELOG.md`, `tools/check_static.py` |
| `no-griefing/docs/` | `HANDOFF.md` (история и итоги прогонов), `PLAN.md` (план добивки), `no-griefing-precheck-minecraft-mod-4.md` (pre-check), `mixin-audit-2026-12-31.md` (аудит 20 миксинов), `reports/` |
| `no-griefing/tests/` | `scenarios/` — консольные A/B-сценарии (`scenario4.sh` — проверенный, `scenario5.sh` — новый для 1.0.2), `harness/` — стенд, `logs/` — логи прогонов 31.12.2026 |
| `no-griefing/artifacts/` | собранный `no-griefing-1.0.1.jar`, `workspace-1.0.0.zip` (JAR 1.0.0 + исходники 1.0.0) |
| `no-griefing/chats/` | экспорты чатов Arena 1–5, в которых мод разрабатывался (01-MINECRAFT-MOD.* → 05-майн-мод-5.json) |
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
