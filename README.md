# HELLBOUND

Кооперативный 3D-рогалик для 1–4 игроков.

**[Скачать игру для Windows x64 · Альфа 02 · ZIP, 66 МБ](https://github.com/nikita-i-sych/HELLBOUND/releases/download/v0.1.0-alpha.2/HELLBOUND-Alpha2-Windows-x64.zip)**

Распакуйте весь архив и запустите `HELLBOUND.exe`. Оставьте `HELLBOUND.pck` рядом. Для игры устанавливать Godot не нужно.

[Страница релиза](https://github.com/nikita-i-sych/HELLBOUND/releases/tag/v0.1.0-alpha.2) · [Как пригласить друзей](https://github.com/nikita-i-sych/HELLBOUND/blob/feature/alpha2-reconnect/game/PLAY_RU.txt)

## Разработка

В Godot запустите основной проект клавишей F5. Для проверки художественного эталона откройте [ArtBenchmark](game/benchmark/ArtBenchmark.tscn) и нажмите F6 в редакторе.

- [Сборка, совместная игра и тесты](game/README.md)
- [Сцена ArtBenchmark и сборка для Windows](game/forge/ink/README.md)
- [Исходники моделей и скрипты Blender](art/)

В хабе подойдите к фигуре и нажмите E. Ведущий запускает отсчёт у врат или через Enter. Настройки открываются через Esc. M показывает карту, Tab открывает снаряжение, J выводит статистику. Если связь оборвалась, дождитесь переподключения или нажмите «Вернуться в отряд» после перезапуска. При выходе ведущего сессия завершается.

## Работа с репозиторием

Установите Git LFS и выполните «git lfs install» перед клонированием. Откройте game/project.godot в Godot 4.7.2.

Храните исходники Blender в art/, экспортируйте модели в game/models/ в формате GLB.

Перед началом работы обновите main через «git pull --ff-only». Создайте ветку через «git switch -c feature/menu», выбрав имя по задаче. После коммита выполните «git push -u origin HEAD» и откройте pull request на GitHub. Договоритесь, кто редактирует каждую сцену и модель.
