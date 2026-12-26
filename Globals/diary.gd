class_name Diary
extends Node
## Дневник игры: пока играют из редактора, сам записывает, где потеряна жизнь, кто ударил, когда просела лавка
## и на что ушло золото. По нему настраивают баланс и роботов. Читает его tools/diary/read.py.
## В обычной сборке молчит. Роботам и проверкам — только по просьбе: diary=путь после «--».

const FOLDER := "user://diary"
const EVERY := 5.0             # раз в столько секунд — строчка «как дела»
const LOOK := 0.25             # как часто сверяет день, боссов и прочее
const NEAR_SHOP := 700.0       # дальше лавку уже не видно

const FOES := ["skeletons", "mushrooms", "bosses", "kikimoras", "crows", "spiders"]
const STINGERS := ["spiders", "kikimoras"]

var game: Node
var hero: Node2D
var hud: Node
var _file: FileAccess
var _t: float = 0.0            # время игры, без пауз
var _next: float = 0.0
var _look: float = LOOK
var _seen := {}                # что уже записано: день, босс, дома…
var _from: Variant = null      # откуда пришёл удар
var _hp: int
var _lives: int
var _shop: int
var _state: int = -1
var _counts := {}              # сколько чего сделано с начала записи

static func open(at: Node) -> void:
	var path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("diary="):
			path = arg.substr(6)
	if path == "":
		if not (OS.has_feature("editor") or OS.has_feature("diary")) or not OS.get_cmdline_user_args().is_empty():
			return
		DirAccess.make_dir_recursive_absolute(FOLDER)
		path = "%s/%s.jsonl" % [FOLDER, Time.get_datetime_string_from_system().replace(":", "-")]
	elif FileAccess.file_exists(path):   # робот перешёл на второй уровень
		path = path.get_basename() + "_2." + path.get_extension()
	var diary := Diary.new()
	diary.game = at
	diary._file = FileAccess.open(path, FileAccess.WRITE)
	if diary._file:
		at.add_child(diary)

func _ready() -> void:
	process_physics_priority = 100   # после героя: видит, что он сделал в этом кадре
	hero = game.player
	hud = game.get_node("UI/HUD")
	_start.call_deferred()           # сохранение к этому времени уже загружено

func _start() -> void:
	_hp = hero.health
	_lives = hero.lives
	_shop = Signals.shop.health
	_write("start", {"scene": game.scene_file_path.get_file().get_basename(), "level": Global.level, "loaded": game.get_node("Manager").loading,
		"version": ProjectSettings.get_setting("application/config/version"), "date": Time.get_datetime_string_from_system(),
		"numbers": Tuning.read(Tuning.NEW), "upgrades": game.upgrades})
	hero.struck.connect(func(from: float): _from = from)
	Signals.player_health_changed.connect(_on_health)
	Signals.shop_health_progress.connect(_on_shop)
	Signals.shop_destroyed.connect(func(): _write("shop_destroyed", {"away": _away()}))
	Signals.skeleton_killed.connect(_count.bind("skeletons"))
	Signals.mushroom_killed.connect(_count.bind("mushrooms"))
	Signals.bought.connect(func(id: String, price: Dictionary): _write("buy", {"id": id, "price": price}))

func _exit_tree() -> void:
	_sample()
	_write("end")
	_file.close()

func _physics_process(delta: float) -> void:
	_t += delta
	_watch_hands()
	_look -= delta
	if _look <= 0.0:
		_look = LOOK
		_watch_world()
	if _t >= _next:
		_next = _t + EVERY
		_sample()

# Что делает герой: удары, шары, корзина, подкаты
func _watch_hands() -> void:
	if hero.state == _state:
		return
	_state = hero.state
	var names := {hero.ATTACK: "hit1", hero.ATTACK1: "hit2", hero.ATTACK2: "hit3", hero.ROUND: "round", hero.ATTACK3: "ball",
		hero.BLOCK: "block", hero.SLIDE: "slide", hero.LASER: "laser", hero.LIGHTNING: "lightning"}
	if names.has(_state):
		_count(names[_state])

func _watch_world() -> void:
	var now := {"day": game.current_day, "night": game.deep_night(), "sieges": game.sieges_won, "boss": game.boss_state,
		"houses": get_tree().get_nodes_in_group("monster_houses").filter(func(h): return not h.is_destroyed).size(),
		"chase": game.chasing, "scene": game.cutscene != null, "lesson": hero.combo_free,
		"immortal": Tuning.immortal, "strong_shop": Tuning.strong_shop}
	if "yaga_state" in game:
		now["yaga"] = game.yaga_state
	for key in now:
		if _seen.get(key) != now[key]:
			_write("now", {"what": key, "is": now[key]})
	_seen = now

func _on_health(_value: int) -> void:
	var lost: int = _hp - hero.health + maxi(_lives - hero.lives, 0) * hero.max_health
	var died: bool = hero.lives < _lives or hero.health <= 0
	_hp = hero.health
	_lives = hero.lives
	if _from == null:
		return
	var who := _culprit(_from)
	_from = null
	if lost > 0:
		_write("hurt", {"who": who, "lost": lost, "died": died})

func _on_shop(value: int) -> void:
	if value < _shop:
		_count("shop_lost" if _away() < NEAR_SHOP else "shop_lost_alone", _shop - value)
	_shop = value

func _away() -> int:
	return roundi(absf(hero.global_position.x - Signals.shop.global_position.x))

# Кто ударил: враги сообщают своё место, а укусы — нет, там ищем ближайшего
func _culprit(from: float) -> String:
	var sting := is_nan(from)
	var best := ""
	var near := 90.0 if sting else 3.0
	for group in STINGERS if sting else FOES:
		for foe: Node2D in get_tree().get_nodes_in_group(group):
			var gap := absf(foe.global_position.x - (hero.global_position.x if sting else from))
			if gap < near:
				near = gap
				best = foe.get_script().resource_path.get_file().get_basename()
	if best != "":
		return best
	for bomb in game.get_node("House").get_children():
		if bomb.has_method("_release_spiders") and absf(bomb.global_position.x - from) < 3.0:
			return "bomb"
	return "flask" if not get_tree().get_nodes_in_group("yaga_flasks").is_empty() else "other"

func _count(what: String, much: int = 1) -> void:
	_counts[what] = _counts.get(what, 0) + much

func _sample() -> void:
	_write("so", {"shop_max": Signals.shop.max_value_health, "hp_max": hero.max_health, "gold": hud.gold_count, "bones": hud.bones_bank_count,
		"blue": hud.diamond_count, "red": hud.red_count, "left": game._siege_remaining, "done": _counts})

func _write(event: String, more := {}) -> void:
	var line := {"t": snappedf(_t, 0.1), "e": event, "day": game.current_day, "night": game.deep_night(), "x": roundi(hero.global_position.x),
		"hp": hero.health, "lives": hero.lives, "shop": Signals.shop.health}
	line.merge(more)
	_file.store_line(JSON.stringify(line))
	_file.flush()   # игру могут закрыть как угодно
