# Стенд для серверных A/B-прогонов (MC 26.4.1 / Fabric 0.20.1 / JDK 25)

Файлы из сессий 31.12.2026:

- `start-server.sh` — запуск сервера с stdin через FIFO (`/home/user/mcserver/stdin.fifo`):
  сценарии пишут в него консольные команды. Путь и JDK в скрипте — из той песочницы,
  при переносе поправить.
- `server.properties` — плоский мир, `level-seed=424242`, `online-mode=false`,
  `server-port=25566`, `pause-when-empty-seconds=-1`.
- `eula.txt` — `eula=true`.

Сам сервер (jar, libraries, world) в репозиторий не входит — поднимается заново:

```bash
curl -L -o fabric-server-launch.jar \
  "https://meta.fabricmc.net/v2/versions/loader/26.4.1/0.20.1/2.0.1/server/jar"
mkdir run && cd run && cp ../server.properties ../eula.txt . && mkdir mods
# для MOD-прогона положить в mods/ нужный no-griefing-*.jar, для VANILLA — оставить пустым
mkdir -p ../ && mkfifo ../stdin.fifo && (tail -f /dev/null > ../stdin.fifo &)
java -Xms512M -Xmx1100M -jar fabric-server-launch.jar nogui < ../stdin.fifo 2>&1 | tee ../server.log
```

Порядок прогона: сначала `scenarioN.sh VANILLA` на **свежем мире** (`rm -rf run/world`),
затем то же на свежем мире с `no-griefing-*.jar` в `mods/` (`MOD`).
Если ванильные позитивные контроли не сработали — результат INVALID, а не PASS.

## Запуск сценариев

```bash
cd tests/scenarios
NG_FIFO=/home/user/mcserver/stdin.fifo NG_LOG=/home/user/mcserver/server.log \
  bash scenario5.sh VANILLA        # сценарий сам печатает COUNT_*/INVALID_* в лог сервера
python3 ../tools/parse_markers.py /home/user/mcserver/server.log VANILLA   # сводка счётчиков
```

- `NG_FIFO` — путь к FIFO сервера (по умолчанию `/home/user/mcserver/stdin.fifo`).
- `NG_LOG` — путь к логу сервера; нужен только §D в `scenario5.sh`, чтобы вытащить
  UUID зомби-владельца снаряда (`data get entity … UUID`).
- Скрипты НЕ исполняемые в репозитории (`bash scenarioN.sh`), права `+x` можно не ставить.

## Ловушки стенда (все проверены живьём 31.12.2026)

1. Геймрулы snake_case (`mob_griefing`), `doFireTick`/`doDaylightCycle` больше нет.
2. `fire_spread_radius_around_player -1` обязателен: без игроков иначе огонь не тикает.
3. **Камень — плохая мишень для крипера**: `blast_resistance 6.0` выживает при
   `ExplosionRadius:3` и в ванили. Считать `dirt` (0.5) или листву.
4. `/damage` принимает РОВНО ОДНУ сущность: селектор на несколько — команда молча
   ничего не делает. Бить по одному: `execute as @e[…,limit=1] run damage @s …`.
5. `createWitherRose` достижим только с `WitherBoss`-убийцей (пиллагер/игрок не запускают).
6. Огонь от лавы вспыхивает и догорает за ~40 с: замер «в конце окна» его не видит.
7. Блейз не берёт в цель не-игрока. Для «враждебного снаряда» — `small_fireball`
   с `Owner:<UUID зомби>`, UUID берётся из лога (`NG_LOG`).
8. Предметы считать через `execute as @e[type=item] run data get entity @s Item.id`,
   а не NBT-селектором с кавычками (экранирование ломается при записи в FIFO).
9. Сущности тикают только в forceload-чанках; селекторы с x/y/z + `distance=` с
   консоли не матчат никого.
10. `/place structure minecraft:desert_pyramid` в 26.4.1 печатает «Generated structure»,
    но блоков не ставит (проверено подсчётом) — структуры так не тестируются.
11. **Не запускать Gradle одновременно с сервером**: 2 CPU / 2 ГБ мало, сервер уходит
    в watchdog-крэш («A single server tick took 62.87 seconds»), сборка зависает.
12. `time pause` — это пауза игрового времени, тики идут (сутки не меняются).
