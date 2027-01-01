# Передача «порядок в репозитории» — 01.01.2027

Пакет от агента, у которого **не было доступа к GitHub** (ни токена, ни `gh`).
Поэтому всё, что нужно следующему агенту с прямым доступом на запись, — здесь.

## Что внутри

| Путь | Что это |
|---|---|
| `README_FIRST.md` | этот файл |
| `changes/order-2027-01-01.patch` | точный diff от `origin/main` (`354f075`) до коммита `c734df4` |
| `repo-after/` | полный снимок дерева репозитория после правок (без `.git`) |
| `CHECKS.txt` | что проверено и чем |

## Как применить

```bash
# 1. чистый клон main
git clone https://github.com/ThrowUp-collab/chats-more.git repo
cd repo
git checkout main          # должен быть 354f075

# 2. применить патч
git apply ../changes/order-2027-01-01.patch

# 3. проверить
python3 no-griefing/tools/check_static.py   # OK: 19 mixins, version 1.0.4, MC 26.4.1
git status

# 4. закоммитить и запушить
git add -A
git commit -m "repo order: chat 10 into chats/, docs actualized, audit of chat 10"
git push origin main
```

Если хочется «разложить руками», а не патчем: `repo-after/` — это готовое дерево,
структура путей совпадает с репозиторием, можно скопировать его файлы поверх чистого
`main` (файлы из `repo-after/` — в корень репозитория).

## Что сделано (кратко)

- Экспорт чата 10 перенесён из корня в `no-griefing/chats/10-майн-мод-10.json`.
- Индексы чатов приведены к 1–10: `no-griefing/chats/README.md`, корневой `README.md`,
  `AGENTS.md`, `no-griefing/README.md`.
- `no-griefing/docs/NEXT-AGENT-2026-12-31.md` — помечен как обновлён до 1.0.4
  (числился «актуальным», но описывал 1.0.3 и 20 миксинов).
- `AGENTS.md` — уточнены версии `scenario4`–`scenario7` (1.0.2/1.0.3), добавлен
  пункт про PR #7 (merge `b13d17d`).
- `no-griefing/README.md` — добавлен блок живых прогонов 01.01.2027.
- `no-griefing/tests/CHECKS.txt` → `no-griefing/archive/transfer-2027-01-01/`
  (+ `README.md`): это акт проверки пакета передачи, а не тест мода.
- Новый `no-griefing/docs/audit-2027-01-01-chat10.md` — аудит экспорта чата 10.

## Что проверено

- PR #7 смержен в `b13d17d` (GitHub API + `git log`).
- Патч 1.0.4 применён: 19 миксинов, версия 1.0.4 (`check_static.py` — OK).
- JAR `no-griefing-1.0.4.jar`: SHA-256 `48a543c7…87cf2`; набор классов в JAR
  совпадает с `no_griefing.mixins.json` (19 миксинов + `NoGriefing`, без `LavaFluidMixin`).
- Откат (вариант 0): `git apply --check -R no-griefing/changes/no-griefing-1.0.4.patch` — OK.
- Живые цифры 1.0.4 сверены с сырыми логами `no-griefing/tests/logs/live-2027-01-01/`:
  доски 56→56, земля 285→285 против ванильных 285→242, огонь ~91 с,
  доски 25→25 против 25→1. Ошибок миксинов в логах нет.
- Патч из этого пакета проверен на чистом `main` (`git apply` + побайтовая сверка
  деревьев) — см. `CHECKS.txt`.

## Ошибки, найденные в экспорте чата 10 (не повторять)

1. Сдвиг нумерации чатов на единицу: «`майн мод 9.json` — экспорт чата 8»
   (на деле это экспорт чата 9).
2. Ссылка на JAR вела на ветку `arena/abf30f56-chats-more` до merge; после merge
   правильная ссылка — `main`.
3. `tests/CHECKS.txt` был закоммичен в `tests/`, хотя это акт проверки пакета
   передачи, а не тест мода.

Подробности — `repo-after/no-griefing/docs/audit-2027-01-01-chat10.md`.

## Чего в пакете нет

- `.git` (история): патч применяется к текущему `main`; при желании историю можно
  получить из любого клона.
- Ничего лишнего: `repo-after/` — это ровно дерево репозитория, включая `other/`
  (не-модовые материалы владельца, они не менялись).
