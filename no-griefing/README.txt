no-griefing — передача из Arena-песочницы, 2026-12-31
=====================================================

ЧТО ЗАГРУЗИТЬ НА GITHUB (репозиторий chats-more)
-------------------------------------------------
Вариант А (проще, через веб-интерфейс GitHub):
  1) files/no-griefing/майн мод 3/scenario4.sh  -> заменить файл
     no-griefing/майн мод 3/scenario4.sh в репозитории.
  2) files/no-griefing/HANDOFF.md               -> заменить
     no-griefing/HANDOFF.md в репозитории.
  Коммит: "scenario4: harness fixes for MC 26.4.1 + Phase 0-2 A/B results"
  (полный текст коммита — в patch/, ниже).

Вариант Б (git на своей машине):
  git apply patch/0001-scenario4-harness-fixes.patch
  (патч от коммита e8bcd89; меняет только scenario4.sh и HANDOFF.md)

По желанию (необязательно):
  precheck/no-griefing-precheck-minecraft-mod-4.md ->
  no-griefing/PRECHECK-2026-12-31.md

НЕ загружать:
  logs/*     — доказательства прогонов; итоги уже в HANDOFF.md.
  JAR мода   — не менялся, SHA-256 совпадает с уже загруженным в репозиторий.
  Сервер/JDK — всё регенерируется (см. harness/).

В архиве:
  patch/    — git format-patch (коммит 6076fab, ветка fix/scenario4-harness-26.4.1)
  files/    — актуальные версии двух изменённых файлов
  precheck/ — отчёт предпроверки мода (MC 26.4.1), эта сессия
  logs/     — vanilla-run3.log (контроль), mod-run.log, vanilla-run2.log (промежуточный)
  harness/  — скрипт запуска сервера + server.properties/eula (как собирался харнес)

Суть изменений и ловушки харнеса 26.4.1 — в конце HANDOFF.md,
раздел «2026-12-31 — Фазы 0–2 выполнены локально».
