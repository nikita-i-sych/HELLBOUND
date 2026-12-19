# Прах и Клятва

Кооперативный 3D-рогалик для 1–4 игроков.

**[Скачать игру для Windows x64 · Альфа 01 · ZIP, 66 МБ](https://github.com/nikita-i-sych/godot-game/releases/download/v0.1.0-alpha.1/Ash-and-Oath-Alpha-Windows-x64.zip)**

Войдите в GitHub под учётной записью с доступом к репозиторию. Распакуйте весь архив и запустите `Ash.exe`. Оставьте `Ash.pck` рядом. Для игры устанавливать Godot не нужно.

[Страница релиза](https://github.com/nikita-i-sych/godot-game/releases/tag/v0.1.0-alpha.1) · [Как пригласить друзей](game/PLAY_RU.txt)

## Разработка

В Godot запустите основной проект клавишей F5. Для проверки художественного эталона откройте [ArtBenchmark](game/benchmark/ArtBenchmark.tscn) и нажмите F6 в редакторе.

- [Сборка, совместная игра и тесты](game/README.md)
- [Сцена ArtBenchmark и сборка для Windows](game/forge/ink/README.md)
- [Исходники моделей и скрипты Blender](art/)

## Работа с репозиторием

Установите Git LFS и выполните «git lfs install» перед клонированием. Откройте game/project.godot в Godot 4.7.2.

Храните исходники Blender в art/, экспортируйте модели в game/models/ в формате GLB.

Перед началом работы обновите main через «git pull --ff-only». Создайте ветку через «git switch -c feature/menu», выбрав имя по задаче. После коммита выполните «git push -u origin HEAD» и откройте pull request на GitHub. Договоритесь, кто редактирует каждую сцену и модель.
