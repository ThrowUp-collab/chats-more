# Передача 1.0.4 — пакет `lava-next-agent-2027-01-01`

Здесь лежит акт проверки пакета передачи, который чат 9 собрал для следующей сессии
(три части < 25 МБ: чистый `main`, reference-копия 1.0.4 и Git bundle).

- `CHECKS.txt` — результаты проверки пакета: чистый снимок `main` на коммите
  `594c022…`, `git bundle verify`, применение `changes/no-griefing-1.0.4.patch`,
  статическая проверка после патча (`19 mixins, version 1.0.4`), лог Gradle-сборки
  и живые A/B-логи.

Важно: пути `repo-main/`, `repo-1.0.4-reference/` и `results/` в `CHECKS.txt`
относились к содержимому пакета, а не к этому репозиторию — поэтому файл перенесён
из `tests/` в архив. Сам пакет применён в `main` через PR #7 (merge `b13d17d`);
исходники и доказательства — `no-griefing/changes/no-griefing-1.0.4.patch`,
`no-griefing/artifacts/no-griefing-1.0.4.jar`, `no-griefing/tests/logs/live-2027-01-01/`.
