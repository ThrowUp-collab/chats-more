# Стенд для серверных A/B-прогонов

Файлы из сессии 31.12.2026 (Fabric server 26.4.1, Loader 0.20.1, Temurin JDK 25):

- `start-server.sh` — запуск сервера с stdin через FIFO (`/home/user/mcserver/stdin.fifo`):
  сценарии пишут в него консольные команды. Путь и JDK в скрипте — из той песочницы,
  при переносе поправить.
- `server.properties` — плоский мир, `level-seed=424242`, `online-mode=false`,
  `server-port=25566`, `pause-when-empty-seconds=-1`.
- `eula.txt` — `eula=true`.

Сам сервер (jar, libraries, world) в репозиторий не входит — поднимается заново:

```bash
curl -L -o fabric-installer.jar https://maven.fabricmc.net/net/fabricmc/fabric-installer/2.0.1/fabric-installer-2.0.1.jar
java -jar fabric-installer.jar server -dir run-vanilla -mcversion 26.4.1 -loader 0.20.1 -downloadMinecraft
# скопировать server.properties и eula.txt в run-vanilla/, затем start-server.sh run-vanilla
```

Порядок прогона: сначала `../scenarios/scenario4.sh VANILLA` на свежем мире,
затем то же на свежем мире с `no-griefing-1.0.1.jar` в `mods/` (`MOD`).
Если ванильные позитивные контроли не сработали — результат INVALID, а не PASS.
Ловушки харнеса 26.4.1 (snake_case gamerule, `fire_spread_radius_around_player`,
селекторы, NBT `carriedBlockState`) описаны в `../../docs/HANDOFF.md`.
