# Архив для следующего агента — 3 части

Монолитный ZIP удалён. Все три части ниже меньше **25 000 000 байт** и являются самостоятельными ZIP-архивами.

| Часть | Размер, байт | Содержание | SHA-256 |
|---|---:|---|---|
| `lava-next-agent-2027-01-01-part1.zip` | 16 013 776 | `repo-main/`, документация, patch, JAR, результаты проверок | `89cdd0b632a98b487f73fe5ea6b79334ba2caea7bff8217b04db44a1ac1e8ff1` |
| `lava-next-agent-2027-01-01-part2.zip` | 15 923 236 | `repo-1.0.4-reference/` | `e488442063bc53c24bfec5c6e398281420c8c1ce5d21208bd2d5f0c06a74ea10` |
| `lava-next-agent-2027-01-01-part3.zip` | 22 789 531 | `repo-main.git.bundle` с Git-историей | `105ea38465c9b82b3099a0ec3e4f8e43fb6e8d204dc8c3c54af3fe4bab0f2ef7` |

Контрольные суммы также сохранены в `lava-next-agent-2027-01-01-parts.sha256`.

## Распаковка

Все части имеют один общий корневой каталог `lava-next-agent-2027-01-01/`. Распакуйте их в ОДИН общий каталог:

```bash
mkdir lava-next-agent-full
unzip -o lava-next-agent-2027-01-01-part1.zip -d lava-next-agent-full
unzip -o lava-next-agent-2027-01-01-part2.zip -d lava-next-agent-full
unzip -o lava-next-agent-2027-01-01-part3.zip -d lava-next-agent-full
cd lava-next-agent-full/lava-next-agent-2027-01-01
sha256sum -c MANIFEST.sha256
```

Не нужно склеивать ZIP-файлы бинарно. После сборки читайте `README_FIRST.md` и `SETUP.md` внутри собранного каталога.

Содержимое payload точно совпадает с исходным монолитным архивом: 706 исходных файлов, из них 705 записей в `MANIFEST.sha256` (сам манифест не входит в свой список). Дополнительно внутри каждой части есть одинаковый `README_PARTS.md` с краткой инструкцией.
