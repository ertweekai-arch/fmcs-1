# ASSET CREDITS

## Сторонние модели (добавлены сообществом)

### Персонажи — "Free Scene"
- Файл: `assets/models/characters/free_scene.glb`
- Источник: пользовательский пак rigged-персонажей "FREE scene" (Sketchfab).
- Два скелетных персонажа (вариант A — шапка/обычная одежда, вариант B — шлем),
  используются как модели бойцов команд 0 и 1
  (`scripts/player/humanoid_model_glb.gd`). Анимации процедурные.
- Лицензия: **не подтверждена** — модель предоставлена владельцем проекта
  для личного использования. Проверьте лицензию на странице источника
  перед любым публичным распространением игры.

### Карта — "Factory" (автор VielaMoonBeam)
- Файл: `assets/maps/street_scene/factory.glb` (конвертирован из
  `VielaMoonBeam_usdz.usdz`, Sketchfab).
- Источник: Sketchfab, модель "Factory" пользователя VielaMoonBeam.
- Используется как карта FACTORY STREET (`scenes/maps/map_street.tscn`).
  Конвертация USDZ → GLB, исправление ориентации оси Y и коллайдеры
  выполнены инструментами проекта.
- Лицензия: **не подтверждена** — см. примечание выше.

### Оружие — fc-weapons (текстурированные GLB, CC0 модели)
- Файлы: `assets/models/weapons/cc0/*.glb` (rifle, carbine, smg, pump_shotgun,
  lmg, marksman, revolver, pistol_ph, combat_knife) и извлечённые текстуры.
- Источник: [zees-games/fc-weapons](https://github.com/zees-games/fc-weapons),
  пак оружия для Fatal Contact; модели на базе CC0-ассетов.
- Используются как view-model игрока (от первого лица, ствол вдоль -Z,
  маззл-сокеты из `aw_attachment_sockets.gd`) и как модели оружия ботов.
- Лицензия репозитория: **MIT**; модели — CC0. Тюнинг (время перезарядки,
  темп огня, отдача) адаптирован из `cfg/addons/fc_weapons/weapon/*.yml`.

### Руки от первого лица — zee-gs-weapons
- Файл: `assets/models/weapons/cc0/arms-rigged.glb` (скелетная рука:
  Glove + Sleeve, без анимаций — позируется кодом).
- Источник: [zees-games/zee-gs-weapons](https://github.com/zees-games/zee-gs-weapons).
- Порт двухкостного IK-рига с обхватом пальцами:
  `scripts/player/view_rigged_arm.gd` (по `zee_rigged_arm.gd`, MIT),
  позирование по grip/fore точкам оружия: `scripts/player/view_arms.gd`.
- Лицензия репозитория: **MIT**.

### Прочие использованные идеи
- KernCore91/-SC-Insurgency-Weapons-Project и OctavianTocan/Low-Poly-Shooter-Pack
  использованы только как справочник механик (структура отдачи, позы держания);
  их ассеты **не** копировались (лицензии не допускают повторное использование).

## Прежний пак (удалён)

### Оружие — "Polygonal Modern Weapons" (удалено в пользу CC0-набора)
- Файлы `assets/models/weapons/*.fbx` + `atlass_1_diffuse.png` удалены:
  FBX импортировались без материалов и UV-совместимого атласа.
- Лицензия: была не подтверждена — замена на CC0 устраняет и проблему
  текстур, и лицензионный риск.

## Процедурные материалы и текстуры

Все текстуры (кирпич, бетон, асфальт, металл, дерево, песок, штукатурка,
ржавчина, плитка, камень) **сгенерированы процедурно** во время выполнения
игры скриптом `scripts/systems/procedural_textures.gd` (albedo + normal +
roughness). Это оригинальные материалы, созданные специально для CLASSIC
STRIKE; карты DESERT TOWN, INDUSTRIAL и OLD DISTRICT целиком построены из
них (`scripts/maps/map_desert.gd`, `map_industrial.gd`, `map_olddistrict.gd`).

## Звук и музыка

Все звуки (шаги по разным поверхностям, выстрелы, интерфейс, захват,
доставка, эмбиент) и музыкальные треки синтезируются при запуске скриптом
`scripts/systems/procedural_sounds.gd` (16-битный PCM). Оригинальная работа.

## Шрифты

Используется встроенный шрифт Godot Engine (лицензия Godot Engine,
MIT License — https://godotengine.org/license).

## Иконка

`icon.svg` — оригинальная графика проекта.

## Движок

- Godot Engine 4.3 — MIT License — https://github.com/godotengine/godot
