class_name Saves
extends RefCounted
## Где лежат сохранения. Ручное одно, утренних несколько: если последнее утро
## уже не спасти, можно вернуться на день-два раньше. Отдельно — перед боем с Королём и после его гибели.

const MANUAL := "user://savegame.cfg"
const KING := "user://autosave_king.cfg"
const HORDE := "user://autosave_horde.cfg"
const MORNING := "user://autosave_%d.cfg"
const MORNINGS := 3   ## Сколько последних утр помнить

static var chosen: String = MANUAL   # какое сохранение загрузит game.gd

## Все сохранения, новые сверху: path, title, day, level, time
static func list() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	_add(found, MANUAL, "Сохранено вами")
	_add(found, KING, "Перед боем с Королём")
	_add(found, HORDE, "После гибели Короля")
	for i in MORNINGS:
		_add(found, MORNING % i, "Утро")
	found.sort_custom(func(a, b): return a["time"] > b["time"])
	return found

static func any() -> bool:
	return not list().is_empty()

static func _add(found: Array[Dictionary], path: String, title: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section("player"):
		return  # файл испорчен: не предлагаем его
	found.append({"path": path, "title": title, "day": int(cfg.get_value("world", "day", 1)),
		"level": Levels.saved(path), "time": float(cfg.get_value("world", "time", FileAccess.get_modified_time(path)))})

## Куда записать это утро. Тот же день после загрузки пишется поверх себя,
## иначе он вытеснил бы более раннее утро, к которому ещё можно вернуться
static func morning_path(day: int, level: int) -> String:
	var mornings := list().filter(func(s): return s["title"] == "Утро")
	for save in mornings:
		if save["day"] == day and save["level"] == level:
			return save["path"]
	for i in MORNINGS:
		if not mornings.any(func(s): return s["path"] == MORNING % i):
			return MORNING % i
	return mornings.back()["path"]  # самое старое

## Запускает игру с этого сохранения: сцена свежая, без врагов и волны из прежней игры
static func start(tree: SceneTree, path: String) -> void:
	chosen = path
	Global.load_on_start = true
	Tuning.from_day = 0
	tree.paused = false
	tree.change_scene_to_file("res://game.tscn")
