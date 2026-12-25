extends Node2D

signal saved(path: String)

@onready var open_button: Button = $"../UI/PauseMenu/Background/Container/OpenButton"
@onready var save_button: Button = $"../UI/PauseMenu/Background/Container/SaveButton"

@onready var _player = $"../Player/Player"
@onready var _hud    = $"../UI/HUD"
@onready var _game   = $".."
@onready var _house1 = $"../House/MonsterHouse"
@onready var _house2 = $"../House/MonsterHouse2"
@onready var _shop   = $"../House/Shop"

const HOUSE_SCENE := preload("res://Building/monster_hous.tscn")
const OLD_SHOP_BONUS := 500  # раньше лавка сразу имела 1000: в старых сохранениях так и останется
const OLD_NIGHT_BONUS := 200  # и столько прибавляла каждая осада
var loading: bool = false  # сцена запущена, чтобы загрузить сохранение
var _house_setup := {}  # исходные параметры домов, чтобы восстановить разрушенный

func _ready() -> void:
	save_button.pressed.connect(func(): _save_game())
	open_button.pressed.connect(_on_open_pressed)
	if Global.load_on_start:
		Global.load_on_start = false
		loading = true
		_load_game.call_deferred()
	for house in [_house1, _house2]:
		_house_setup[house.name] = {"position": house.position, "home_hearth": house.home_hearth, "royal": house.royal}

func _on_open_pressed() -> void:
	LoadScreen.open($"../UI/PauseMenu", $"../UI/PauseMenu/Background/Container", open_button)

## Каждое утро — в свой файл, ручное сохранение не трогаем
func save_morning() -> void:
	if _save_game(Saves.morning_path(_game.current_day, Global.level, _place())):
		_hud.hint("Игра сохранена")

## Король вышел: проиграл ему — начинай прямо с боя
func save_king() -> void:
	if _save_game(Saves.at(Saves.KING, _place())):
		_hud.hint("Игра сохранена")

## Король пал: проиграл его войску — начинай с последнего боя, а не с Короля
func save_horde() -> void:
	if _save_game(Saves.at(Saves.HORDE, _place())):
		_hud.hint("Игра сохранена")

## Баба-яга прилетела на бой
func save_yaga() -> void:
	if _save_game(Saves.at(Saves.YAGA, _place())):
		_hud.hint("Игра сохранена")

# Какой это уровень в Globals/places.gd
func _place() -> int:
	return _game.level_number - 1

func _save_game(path: String = "") -> bool:
	if path == "":
		path = Saves.at(Saves.MANUAL, _place())
	if Tuning.testing:
		_hud.hint(Tuning.NOT_SAVED)
		return false
	if not _game.saving:
		_hud.hint("Здесь сохраниться нельзя")
		return false
	if not _player.alive or _player.state == _player.DEATH:
		return false  # герой уже погибает: такое сохранение нельзя было бы продолжить
	var cfg := ConfigFile.new()

	cfg.set_value("player", "health",  _player.health)
	cfg.set_value("player", "lives",   _player.lives)
	cfg.set_value("player", "life_fill", _player.life_fill)
	cfg.set_value("player", "magnet_left", _player.magnet_left)
	cfg.set_value("player", "pos_x",   _player.position.x)
	cfg.set_value("player", "pos_y",   _player.position.y)

	cfg.set_value("player", "laser_unlocked", _player.laser_unlocked)
	cfg.set_value("player", "laser_charged",  _player.laser_charged)
	cfg.set_value("player", "laser_spare",    _player.laser_spare)
	var loot := _loot_unpicked()
	cfg.set_value("hud", "red",        _hud.red_count + loot.red)

	cfg.set_value("hud", "gold",       _hud.gold_count + loot.gold)
	cfg.set_value("hud", "diamond",    _hud.diamond_count + loot.diamond)
	cfg.set_value("hud", "killed",     _hud.killed_count)
	cfg.set_value("hud", "bones_bank", _hud.bones_bank_count)
	cfg.set_value("hud", "skill",      _hud.skill_count)

	cfg.set_value("trade", "upgrades", _game.upgrades)
	cfg.set_value("world", "day",      _game.current_day)
	cfg.set_value("world", "story",    _game.story_stage)
	cfg.set_value("world", "house_fell", _game.house_fell_day)
	cfg.set_value("world", "level",    Global.level)
	cfg.set_value("world", "place",    _place())
	cfg.set_value("world", "time",     Time.get_unix_time_from_system())

	cfg.set_value("houses", "house1",  _house_health(_house1))
	cfg.set_value("houses", "house2",  _house_health(_house2))
	cfg.set_value("houses", "found1",  _heart_found(_house1))
	cfg.set_value("houses", "found2",  _heart_found(_house2))
	cfg.set_value("houses", "swapped", _game.houses_swapped)
	cfg.set_value("houses", "shop",    _shop.health)
	cfg.set_value("houses", "shop_bonus", _game.shop_bonus)
	cfg.set_value("world", "sieges_won", _game.sieges_won)

	var king = _game.king
	var king_alive: bool = is_instance_valid(king) and king.alive
	cfg.set_value("boss", "state",     _game.boss_state)
	if is_instance_valid(king) and not king.alive:  # Король как раз падает: войско вырвется сразу после загрузки
		cfg.set_value("boss", "state", _game.Boss.LAST_STAND)
	cfg.set_value("boss", "health",    king.health if king_alive else 0)
	cfg.set_value("boss", "pos_x",     _house_setup["MonsterHouse2"]["position"].x)
	if is_instance_valid(king):
		cfg.set_value("boss", "pos_x", king.position.x)
	elif is_instance_valid(_game.horde):
		cfg.set_value("boss", "pos_x", _game.horde.grave_x)
		cfg.set_value("boss", "horde", Vector2i(_game.horde.skeletons_left(), _game.horde.spiders_left()))

	_game.save_own(cfg)
	if cfg.save(path) != OK:
		return false
	saved.emit(path)
	return true

# Монеты и алмазы на земле в сохранение не пишутся, а дом пишется уже руинами.
# Поэтому неподобранное и награда дома, который ещё падает, идут в карман: иначе после загрузки их нет нигде
func _loot_unpicked() -> Dictionary:
	var loot := {"gold": 0, "diamond": 0, "red": 0}
	for piece in get_tree().get_nodes_in_group("loot"):
		if piece._gone or piece.is_in_group("road_coins"):  # монеты на тропе ждут героя и после загрузки (swamp.gd)
			continue
		if piece is Gold:
			loot.gold += piece.value
		else:
			loot["red" if piece.red else "diamond"] += piece.value
	for house in [_house1, _house2]:
		if is_instance_valid(house) and house.reward_pending:
			var reward: Dictionary = house.reward()
			for kind in loot:
				loot[kind] += reward[kind]
	return loot

## В админской панели поменяли здоровье домов: с ним и отстроится разрушенный
func resize_house(royal: bool, full: int) -> void:
	for setup in _house_setup.values():
		if setup["royal"] == royal:
			setup["home_hearth"] = full

# Разрушенный дом удалён из сцены — его здоровье 0
func _house_health(house) -> int:
	if not is_instance_valid(house) or house.is_destroyed:
		return 0
	return house.current_health

func _heart_found(house) -> bool:
	return is_instance_valid(house) and house.heart_found

# Приводит дом к сохранённому здоровью: рушит целый или отстраивает разрушенный
func _restore_house(house, house_name: String, saved_health: int, found: bool):
	var standing: bool = is_instance_valid(house) and not house.is_destroyed
	if saved_health <= 0:
		if standing:
			house.collapse()
		return house
	if not standing:
		var setup: Dictionary = _house_setup[house_name]
		for ruin in get_tree().get_nodes_in_group("house_ruins"):
			if ruin.position.is_equal_approx(setup["position"]):
				ruin.queue_free()
		house = HOUSE_SCENE.instantiate()
		house.position = setup["position"]
		house.home_hearth = setup["home_hearth"]
		house.royal = setup["royal"]
		_shop.get_parent().add_child(house)
		_game.register_house(house)
	house.current_health = mini(saved_health, house.home_hearth)
	# В старых сохранениях отметки нет: раненый дом — значит, сердце уже находили
	house.heart_found = found or house.current_health < house.home_hearth
	house._update_zone_visuals()
	return house


func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(Saves.chosen) != OK:
		return

	# --- Улучшения (раньше здоровья: они меняют максимумы) ---
	_game.shop_bonus = cfg.get_value("houses", "shop_bonus", OLD_SHOP_BONUS)
	# В старых сохранениях осады не считали, но за каждую лавка крепла
	_game.sieges_won = cfg.get_value("world", "sieges_won", roundi(float(_game.shop_bonus) / OLD_NIGHT_BONUS))
	var upgrades: Dictionary = cfg.get_value("trade", "upgrades", {})
	if not upgrades.has("reach"):
		upgrades["reach"] = upgrades.get("basket", 0)  # раньше дальность броска давала корзина
	_game.set_upgrades(upgrades)

	# --- Герой ---
	_player.health   = clampi(cfg.get_value("player", "health", _player.max_health), 1, _player.max_health)
	_player.lives    = cfg.get_value("player", "lives",  _player.max_lives)
	_player.life_fill = cfg.get_value("player", "life_fill", 0.0)
	_player.magnet_left = cfg.get_value("player", "magnet_left", 0.0)
	_player.position = Vector2(
		cfg.get_value("player", "pos_x", _player.position.x),
		cfg.get_value("player", "pos_y", _player.position.y)
	)
	Signals.player_died.emit(_player.lives)  # сбрасывает полосу на максимум, поэтому раньше здоровья
	Signals.player_health_changed.emit(_player.health)
	Signals.life_fill_changed.emit(_player.life_fill)

	# В старых сохранениях дара нет: если дом уже разрушен, считаем его полученным
	var house_fallen: bool = cfg.get_value("houses", "house1", 1) <= 0 or cfg.get_value("houses", "house2", 1) <= 0
	_player.laser_unlocked = cfg.get_value("player", "laser_unlocked", house_fallen)
	_player.laser_charged  = cfg.get_value("player", "laser_charged",  house_fallen)
	_player.laser_spare    = cfg.get_value("player", "laser_spare",    0)
	_player.notify_laser()

	# --- HUD ---
	_hud.load_state({
		"gold":       cfg.get_value("hud", "gold",       0),
		"diamond":    cfg.get_value("hud", "diamond",    0),
		"killed":     cfg.get_value("hud", "killed",     0),
		"bones_bank": cfg.get_value("hud", "bones_bank", 0),
		"skill":      cfg.get_value("hud", "skill",      0),
		"red":        cfg.get_value("hud", "red", cfg.get_value("hud", "tokens", 0)),  # раньше это были билеты
	})

	# --- День ---
	# В старых сохранениях дня гибели нет: логово ждёт только своего дня, как раньше
	_game.house_fell_day = cfg.get_value("world", "house_fell", 1 if cfg.get_value("houses", "house1", 1) <= 0 else 0)
	_game.restore_day(cfg.get_value("world", "day", 1), cfg.get_value("world", "story", 0))

	# --- Дома ---
	_house1 = _restore_house(_house1, "MonsterHouse",
		cfg.get_value("houses", "house1", _house_setup["MonsterHouse"]["home_hearth"]), cfg.get_value("houses", "found1", false))
	_house2 = _restore_house(_house2, "MonsterHouse2",
		cfg.get_value("houses", "house2", _house_setup["MonsterHouse2"]["home_hearth"]), cfg.get_value("houses", "found2", false))

	# --- Босс ---
	_game.restore_boss(cfg.get_value("boss", "state", 0),
		cfg.get_value("boss", "health", 0), cfg.get_value("boss", "pos_x", 0.0),
		cfg.get_value("boss", "horde", Vector2i(-1, -1)))
	# shop.health имеет setter → автоматически emit Signals.shop_health_progress → HUD обновится
	var shop_health: int = cfg.get_value("houses", "shop", _shop.home_hearth)
	# В старых сохранениях здоровье лавки могло уйти в минус — это не должно быть мгновенным поражением
	_shop.health = shop_health if shop_health > 0 else _shop.home_hearth
	_game.load_own(cfg)
