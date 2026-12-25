class_name Saves
extends RefCounted
## Где лежат сохранения. Ручное одно, утренних несколько: если последнее утро
## уже не спасти, можно вернуться на день-два раньше. Отдельно — перед боем с Королём и после его гибели.
## Начало следующего уровня не стирается: с него можно пройти уровень заново, пока новая игра не дойдёт до него опять.
## У каждого уровня свой набор: у болота к имени файла прибавляется swamp_ (Globals/places.gd).

const MANUAL := "user://savegame.cfg"
const KING := "user://autosave_king.cfg"
const HORDE := "user://autosave_horde.cfg"
const YAGA := "user://autosave_yaga.cfg"
const MORNING := "user://autosave_%d.cfg"
const START := "user://autosave_start.cfg"
const MORNINGS := 3   ## Сколько последних утр помнить

static var chosen: String = MANUAL   # какое сохранение загрузит game.gd

## Все сохранения, новые сверху: path, place, title, day, level, time
static func list() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for place in Places.LIST.size():
		_add(found, START, place, Places.LIST[place]["start"])
		_add(found, MANUAL, place, "Сохранено вами")
		_add(found, KING, place, "Перед боем с Королём")
		_add(found, HORDE, place, "После гибели Короля")
		_add(found, YAGA, place, "Перед боем с Бабой-ягой")
		for i in MORNINGS:
			_add(found, MORNING % i, place, "Утро")
	found.sort_custom(func(a, b): return a["time"] > b["time"])
	return found

static func any() -> bool:
	return not list().is_empty()

## Тот же файл, но для этого уровня
static func at(path: String, place: int) -> String:
	return path.replace("user://", "user://" + Places.LIST[place]["saves"])

static func _add(found: Array[Dictionary], base: String, place: int, title: String) -> void:
	var path := at(base, place)
	if not FileAccess.file_exists(path):
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not (cfg.has_section("player") or cfg.has_section("loot")):
		return  # файл испорчен: не предлагаем его
	found.append({"path": path, "place": place, "title": title, "day": int(cfg.get_value("world", "day", 1)),
		"level": Levels.saved(path), "time": float(cfg.get_value("world", "time", FileAccess.get_modified_time(path)))})

## Куда записать это утро. Тот же день после загрузки пишется поверх себя,
## иначе он вытеснил бы более раннее утро, к которому ещё можно вернуться
static func morning_path(day: int, level: int, place: int = 0) -> String:
	var mornings := list().filter(func(s): return s["title"] == "Утро" and s["place"] == place)
	for save in mornings:
		if save["day"] == day and save["level"] == level:
			return save["path"]
	for i in MORNINGS:
		var path := at(MORNING % i, place)
		if not mornings.any(func(s): return s["path"] == path):
			return path
	return mornings.back()["path"]  # самое старое

## Лукьян дошёл до следующего уровня: с чем и на какой сложности
static func keep_start(place: int) -> void:
	if Tuning.testing:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("loot", "road", Global.road_loot)
	cfg.set_value("world", "place", place)
	cfg.set_value("world", "level", Global.level)
	cfg.set_value("world", "time", Time.get_unix_time_from_system())
	cfg.save(at(START, place))

## Запускает игру с этого сохранения: сцена свежая, без врагов и волны из прежней игры
static func start(tree: SceneTree, path: String) -> void:
	chosen = path
	var cfg := ConfigFile.new()
	cfg.load(path)
	Places.now = clampi(int(cfg.get_value("world", "place", 0)), 0, Places.LIST.size() - 1)   # в старых сохранениях — лавка
	var begun := ConfigFile.new()   # с чем пришёл на этот уровень: пригодится, если начнёт его заново
	begun.load(at(START, Places.now))
	Global.road_loot = begun.get_value("loot", "road", {})
	tree.paused = false
	if cfg.has_section("loot"):
		Global.level = Levels.saved(path)
		Places.start(tree, Places.now)
		return
	Global.load_on_start = true
	Tuning.from_day = 0
	tree.change_scene_to_file(Places.LIST[Places.now]["scene"])
