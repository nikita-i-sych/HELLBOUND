# Прах и Клятва

Кооперативный 3D-рогалик для одного–четырёх игроков. В Godot запустите основной проект клавишей F5. Для проверки художественного эталона откройте [ArtBenchmark](game/benchmark/ArtBenchmark.tscn) и нажмите F6 в редакторе.

- [Запуск Windows-альфы и приглашение друзей](game/PLAY_RU.txt)
- [Сборка, совместная игра и тесты](game/README.md)
- [Сцена ArtBenchmark и сборка для Windows](game/forge/ink/README.md)
- [Исходники моделей и скрипты Blender](art/)

## Работа с репозиторием

Установите Git LFS и выполните «git lfs install» перед клонированием. Откройте game/project.godot в Godot 4.7.2.

Храните исходники Blender в art/, экспортируйте модели в game/models/ в формате GLB.

Перед началом работы обновите main через «git pull --ff-only». Создайте ветку через «git switch -c feature/menu», выбрав имя по задаче. После коммита выполните «git push -u origin HEAD» и откройте pull request на GitHub. Договоритесь, кто редактирует каждую сцену и модель.
