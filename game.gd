extends Node2D

@export var morning_time = 60.0 ## Время перехода утро/день/вечер/ночь
@export var skeleton_wave_count: int = 10  ## Скелетов в первую ночь осады
@export var skeleton_wave_growth: int = 4  ## На сколько больше скелетов каждую следующую ночь
@export var skeleton_wave_max: int = 40    ## Максимум скелетов за ночь
@export var siege_spawn_interval: float = 1.0 ## Пауза между скелетами волны (сек)
@export var siege_spawn_x: float = 5400.0  ## Откуда идёт волна (± от магазина)
@export var siege_speed: int = 110         ## Скорость скелетов волны
@export var siege_gold: int = 20           ## Золото за отбитую осаду (x номер ночи)
@export var siege_tokens: int = 1          ## Билеты за отбитую осаду
@export var siege_diamonds: int = 2        ## Алмазы за отбитую осаду
@export var boss_skeleton_limit: int = 20  ## Король не призывает свиту, если скелетов уже столько
@export_group("История")
@export var first_house_day: int = 4       ## В какой день находится первый Дом монстров (слева)
@export var first_house_health: int = 1100 ## Его здоровье
@export var lair_day: int = 7              ## В какой день просыпается Король и появляется его логово (справа)
@export var lair_health: int = 2000        ## Здоровье логова
@export var wanderer_interval: float = 25.0 ## Пока домов нет, раз в столько секунд из чащи выходит скелет
@export var show_story: bool = true        ## Показывать страницы истории
@export var start_day: int = 1             ## Для проверки: начать сразу с этого дня
@export_group("Сложность")
@export var difficulty_start: float = 0.7  ## Сила врагов в первые дни (1.0 — обычная)
@export var difficulty_days: int = 3       ## Раз в сколько дней она растёт
@export var difficulty_step: float = 0.1   ## На сколько растёт, пока не дойдёт до обычной
@export var difficulty_late_step: float = 0.05 ## На сколько растёт после этого
@export var difficulty_max: float = 1.5    ## Предел
@export_group("")
@export var trade_distance: float = 200.0  ## На каком расстоянии от лавки можно торговать
@export var floor_y: float = 610.0        ## Y-координата пола для спавна скелетов
@export var world_edge_x: float = 5600.0  ## Граница мира по X
@export var edge_fade_start: float = 220.0 ## Дистанция начала затемнения

@onready var light = $DirectionalLight2D
@onready var day_text = $UI/Day
@onready var animate_play = $UI/AnimationPlayer
@onready var timer = $DayNight
@onready var player = $Player/Player
@onready var timer_spavn = $Mobs/TimerSpavn
@onready var day_nigth = $UI/HUD/MarginContainer/VBoxContainer/Row1/LevelValue
@onready var pause_menu = $UI/PauseMenu
@onready var edge_overlay: ColorRect = $UI/EdgeOverlay

enum {MORNING, DAY, EVENING, NIGHT}
enum Boss {SLEEPING, ALIVE, DEFEATED}


var skeleton_scene = preload("res://Mobs/skeleton.tscn")
var king_scene = preload("res://Mobs/skeleton_king.tscn")
var _defeated: bool = false
var _near_shop: bool = false
# Купленные улучшения (уровни) и значения без улучшений
var upgrades := {"sword": 0, "vitality": 0, "walls": 0, "magnet": 0}
var _base_hero_health: int
var _base_shop_health: int
var _base_magnet_time: float
var boss_state: int = Boss.SLEEPING
var king: SkeletonKing = null
var skeleton_l_r: bool          # с какого края выйдет следующий скелет
var _siege_night: int = 0
var _siege_to_spawn: int = 0    # ещё не вышли на поле
var _siege_remaining: int = 0   # ещё не убиты (включая не вышедших)
var _siege_text: Label
var _siege_tween: Tween
var _lights_alpha: float = 1.0  # текущий modulate.a огней сущностей
var state = MORNING
var day_count: int        # день, который наступит со следующим утром
var current_day: int = 1  # день на экране
var story_stage: int = 0  # 0 — лавка, 1 — найден первый дом, 2 — проснулся Король
var _story_wait: float = 0.0
var _wanderers: Timer
var _edge_warning: EdgeWarning
var _sky: ForestSky                # луна, солнце и лучи
var _tutorial: Tutorial            # только в первый день новой игры

# Выполняется раньше _ready детей: счётчик не должен переживать перезапуск сцены
func _enter_tree() -> void:
	Global.sceleton_count = 0
	# Дома спят, пока не придёт их день
	$House/MonsterHouse.home_hearth = first_house_health
	$House/MonsterHouse2.home_hearth = lair_health
	$House/MonsterHouse2.royal = true
	for house in [$House/MonsterHouse, $House/MonsterHouse2]:
		house.dormant = true
	current_day = start_day
	_update_difficulty()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
	elif event.is_action_pressed("trade") and _near_shop and not _defeated and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open_trade()

func _toggle_pause() -> void:
	if _defeated:
		return
	get_tree().paused = !get_tree().paused
	pause_menu.visible = get_tree().paused

func _ready() -> void:
	pause_menu.visible = false
	pause_menu.resume_pressed.connect(_toggle_pause)
	pause_menu.menu_pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://UI/MainMenu/main.tscn"))
	pause_menu.quit_pressed.connect(func(): get_tree().quit())
	light.enabled = true
	_sky = ForestSky.add(self, $BG, light)
	day_count = start_day
	add_day_text()
	day_text_play()
	timer.wait_time = morning_time
	Global.ensure_key("trade", KEY_F)
	_base_hero_health = player.max_health
	_base_shop_health = Signals.shop.max_value_health
	_base_magnet_time = player.magnet_time
	Signals.shop_destroyed.connect(_on_shop_destroyed)
	_setup_siege()
	for house in get_tree().get_nodes_in_group("monster_houses"):
		register_house(house)
	_setup_wanderers()
	var guide := Guide.new()
	guide.game = self
	$UI.add_child(guide)
	if start_day == 1 and not $Manager.loading:
		_tutorial = Tutorial.new()
		_tutorial.game = self
		$UI.add_child(_tutorial)
	if show_story and start_day == 1 and not Global.intro_seen and not $Manager.loading:
		Global.intro_seen = true
		_show_story.call_deferred(Story.INTRO)

	
func _on_day_night_timeout() -> void:
## Машина состояний для перехода дня и ночи + счет прожитых дней
	match state:
		MORNING:
			add_day_text()	# Переход Дня. Для выбора другого времени суток переместить
			day_text_play() # Переход Дня. Для выбора другого времени суток переместить
			day_count += 1	 # Переход Дня. Для выбора другого времени суток переместить
			morning_state()
		EVENING:
			evening_state()
		NIGHT:
			start_siege()

	if state < 3:
		@warning_ignore("int_as_enum_without_cast")
		state += 1
	else:
		state = MORNING

func morning_state():
	var tween = get_tree().create_tween()
	tween.tween_property(light, "energy", 0.3, morning_time)
	_tween_entity_lights(0.0, morning_time)
	_sky.morning(morning_time)

func evening_state():
	var tween = get_tree().create_tween()
	tween.tween_property(light, "energy", 0.9, morning_time)
	_tween_entity_lights(1.0, morning_time)
	_sky.evening(morning_time)

func _tween_entity_lights(target_alpha: float, duration: float) -> void:
	_lights_alpha = target_alpha
	# Гасит/зажигает освещение обьектов
	for node in get_tree().get_nodes_in_group("entity_lights"):
		var t = create_tween()
		t.tween_property(node, "modulate:a", target_alpha, duration)
	# Гасит/зажигает слои освещения в сцене BG (Background)
	for node in get_tree().get_nodes_in_group("bg_lights"):
		var t = create_tween()
		t.tween_property(node, "modulate:a", target_alpha, duration)
func _process(delta: float) -> void:
	_update_story(delta)
	_update_sound()
	_update_edge_fade()
	_update_shop_zone()

# Музыка идёт за событиями: день, осада, Король. Вечером и ночью поют сверчки
func _update_sound() -> void:
	if _defeated:
		Sounds.music("")
	elif is_instance_valid(king) and king.alive:
		Sounds.music("Музыка_Король")
	elif _siege_remaining > 0:
		Sounds.music("Музыка_ночная_осада")
	else:
		Sounds.music("Музыка_день")
	Sounds.ambient("Ночной_лес" if _lights_alpha > 0.5 else "")

func _update_edge_fade() -> void:
	if not player:
		return
	var dist = world_edge_x - abs(player.global_position.x)
	var alpha = clamp(remap(dist, edge_fade_start, 0.0, 0.0, 1.0), 0.0, 1.0)
	edge_overlay.modulate.a = alpha
	if not _edge_warning:
		_edge_warning = EdgeWarning.new()
		$UI.add_child(_edge_warning)  # после EdgeOverlay, поэтому видно поверх темноты
	_edge_warning.update_warning(alpha, -signf(player.global_position.x))

func day_text_play():
	animate_play.play("Day_text_fade")

func add_day_text():
	current_day = day_count
	_update_difficulty()
	day_text.text = "День " + str(day_count)
	day_nigth.text = str(day_count)

# ─── История и сложность ─────────────────────────────────────────────────────

# Первые дни легче обычного, каждые difficulty_days дней враги крепнут
func _update_difficulty() -> void:
	var steps := floori((current_day - 1) / float(difficulty_days))
	var to_normal := ceili((1.0 - difficulty_start) / difficulty_step - 0.001)
	if steps <= to_normal:
		Global.difficulty = minf(difficulty_start + steps * difficulty_step, 1.0)
	else:
		Global.difficulty = minf(1.0 + (steps - to_normal) * difficulty_late_step, difficulty_max)

func _stage_for_day(day: int) -> int:
	if day >= lair_day:
		return 2
	return 1 if day >= first_house_day else 0

# Новая глава начинается утром своего дня, но не посреди недобитой осады (ждём не дольше минуты)
func _update_story(delta: float) -> void:
	var stage := _stage_for_day(current_day)
	if stage <= story_stage or _defeated or not player.alive:
		return
	_story_wait += delta
	if _siege_remaining > 0 and _story_wait < 60.0:
		return
	_story_wait = 0.0
	story_stage = stage
	_awaken_houses()
	if show_story:
		_show_story(Story.KING_LAIR if stage == 2 else Story.FIRST_HOUSE)

func _awaken_houses() -> void:
	var houses := ["House/MonsterHouse", "House/MonsterHouse2"]
	for i in mini(story_stage, houses.size()):
		var house := get_node_or_null(houses[i])  # разрушенного дома в сцене уже нет
		if house:
			house.awaken()

func _show_story(pages: Array) -> void:
	if get_tree().paused or _defeated:
		return
	get_tree().paused = true
	var screen := StoryScreen.new()
	screen.pages = pages
	screen.closed.connect(func(): get_tree().paused = false)
	add_child(screen)

# Вызывается из manager.gd при загрузке: день начинается с утра
func restore_day(day: int, stage: int) -> void:
	day_count = day
	add_day_text()
	story_stage = stage
	_awaken_houses()

# Пока логова не найдены, из чащи иногда выходят одиночные скелеты
func _setup_wanderers() -> void:
	_wanderers = Timer.new()
	_wanderers.wait_time = wanderer_interval
	_wanderers.autostart = true
	_wanderers.timeout.connect(_on_wanderer_timeout)
	add_child(_wanderers)

func _on_wanderer_timeout() -> void:
	var house_works := get_tree().get_nodes_in_group("monster_houses").any(
		func(h): return not h.dormant and not h.is_destroyed)
	if house_works or _siege_remaining > 0 or boss_state == Boss.ALIVE or Global.sceleton_count >= 6:
		return
	_spawn_from_edge(80)

# ─── Ночная осада ────────────────────────────────────────────────────────────

func _setup_siege() -> void:
	timer_spavn.stop()
	timer_spavn.wait_time = siege_spawn_interval
	timer_spavn.timeout.connect(_on_siege_spawn_timeout)
	# Надпись в стиле "День N", но на всю ширину экрана и чуть ниже
	_siege_text = Label.new()
	_siege_text.add_theme_font_size_override("font_size", 60)
	_siege_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_siege_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_siege_text.modulate.a = 0.0
	$UI.add_child(_siege_text)
	_siege_text.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_siege_text.position.y = 230.0

## Запускает волну. Недобитые с прошлой ночи остаются в счёте.
func start_siege() -> void:
	_siege_night = current_day
	var count := mini(skeleton_wave_count + (_siege_night - 1) * skeleton_wave_growth, skeleton_wave_max)
	count = maxi(roundi(count * Global.difficulty), 1)
	_siege_to_spawn += count
	_siege_remaining += count
	_show_siege_text("Ночь %d: скелеты идут!" % _siege_night)
	player.recharge_laser()
	timer_spavn.start()

func _on_siege_spawn_timeout() -> void:
	if _siege_to_spawn > 0:
		_siege_to_spawn -= 1
		_spawn_siege_skeleton()
	if _siege_to_spawn == 0:
		timer_spavn.stop()

func _spawn_siege_skeleton() -> void:
	_spawn_from_edge(siege_speed).died.connect(_on_siege_skeleton_died)

func _spawn_from_edge(walk_speed: int) -> Node2D:
	var sk = skeleton_scene.instantiate()
	sk.speed = walk_speed
	sk.position = Vector2(siege_spawn_x if skeleton_l_r else -siege_spawn_x, floor_y)
	skeleton_l_r = not skeleton_l_r
	$Mobs.add_child(sk)
	sk.get_node("Light").modulate.a = _lights_alpha
	Global.sceleton_count += 1
	return sk

func _on_siege_skeleton_died() -> void:
	_siege_remaining -= 1
	if _siege_remaining == 0:
		var gold := siege_gold * _siege_night
		Signals.gold_changed.emit(gold)
		Signals.diamond_changed.emit(siege_diamonds)
		Signals.tokens_changed.emit(siege_tokens)
		_show_siege_text("Осада отбита! +%d 💰 +%d 💎 +%d 🎫" % [gold, siege_diamonds, siege_tokens])

func _show_siege_text(text: String) -> void:
	_siege_text.text = text
	if _siege_tween:
		_siege_tween.kill()  # новая надпись вытесняет прежнюю
	_siege_tween = _siege_text.create_tween()
	_siege_tween.tween_property(_siege_text, "modulate:a", 0.9, 0.7)
	_siege_tween.tween_interval(2.0)
	_siege_tween.tween_property(_siege_text, "modulate:a", 0.0, 1.0)

# ─── Торговля ────────────────────────────────────────────────────────────────

func _update_shop_zone() -> void:
	var near: bool = abs(player.global_position.x - Signals.shop.global_position.x) <= trade_distance
	if near and not _near_shop:
		$UI/HUD.hint("[F] — торговать в лавке")
	_near_shop = near
	player.near_shop = near  # возле лавки герой лечится быстрее

func open_trade() -> void:
	if is_instance_valid(_tutorial):
		_tutorial.learn("trade")
	get_tree().paused = true
	var screen := TradeScreen.new()
	screen.game = self
	screen.hud = $UI/HUD
	screen.closed.connect(func(): get_tree().paused = false)
	add_child(screen)

# Пересчитывает характеристики из уровней. Используется при покупке и при загрузке
func set_upgrades(levels: Dictionary) -> void:
	upgrades.merge(levels, true)  # в старых сохранениях нет новых улучшений
	player.sword_bonus = upgrades["sword"] * TradeScreen.SWORD_STEP
	player.max_health = _base_hero_health + upgrades["vitality"] * TradeScreen.VITALITY_STEP
	Signals.shop.max_value_health = _base_shop_health + upgrades["walls"] * TradeScreen.WALLS_STEP
	player.magnet_time = _base_magnet_time + upgrades["magnet"] * TradeScreen.MAGNET_STEP
	$UI/HUD.healt_recarge()  # новые максимумы полос
	Signals.player_health_changed.emit(player.health)

# ─── Поражение ───────────────────────────────────────────────────────────────

func _on_shop_destroyed() -> void:
	_defeated = true
	Sounds.music("")  # тишина: игра на паузе, _process уже не сработает
	Sounds.ui("Лавка_разрушена")
	get_tree().paused = true
	var screen := DefeatScreen.new()
	screen.has_save = FileAccess.file_exists($Manager.SAVE_PATH)
	screen.days = int(day_nigth.text)
	screen.killed = $UI/HUD.killed_count
	add_child(screen)

# ─── Босс: Король скелетов ───────────────────────────────────────────────────

func register_house(house: Node2D) -> void:
	house.destroyed.connect(_on_house_destroyed)

func _on_house_destroyed(house: Node2D) -> void:
	_give_moon_gift(house)
	if boss_state != Boss.SLEEPING:
		return
	if not house.royal:
		_show_siege_text("Дом пал... Что-то шевелится под землёй")
		return
	boss_state = Boss.ALIVE
	var spawn_x := house.global_position.x
	_show_siege_text("Король скелетов вышел на бой!")
	await get_tree().create_timer(2.5, false).timeout
	# За это время могли загрузить сохранение
	if boss_state == Boss.ALIVE and not is_instance_valid(king):
		_spawn_king(spawn_x)

# Из дерева разрушенного дома вылетает осколок Лунного Шара и даёт герою лазер
func _give_moon_gift(house: Node2D) -> void:
	if player.laser_unlocked:
		return
	player.unlock_laser()  # сразу, чтобы сохранение во время полёта осколка не потеряло дар
	var shard := MoonShard.new()
	shard.target = player
	shard.arrived.connect(func():
		player.notify_laser()
		if player.laser_unlocked:
			_show_siege_text("Дар Лунного Шара: лазер! [E]"))
	add_child(shard)
	shard.global_position = house.global_position + Vector2(-399, 80)  # сердце в дереве

func _spawn_king(x: float, saved_health: int = 0) -> void:
	king = king_scene.instantiate()
	king.health = saved_health
	king.position = Vector2(x, SkeletonKing.FLOOR_Y)
	king.summon_requested.connect(_on_king_summon)
	king.died.connect(_on_king_died)
	$Mobs.add_child(king)
	king.lights.modulate.a = _lights_alpha
	Signals.boss_health_changed.emit(king.health, king.king_health)

func _on_king_summon(count: int, from: Vector2) -> void:
	for i in count:
		if Global.sceleton_count >= boss_skeleton_limit:
			return
		var sk = skeleton_scene.instantiate()
		sk.position = Vector2(from.x + randf_range(-120.0, 120.0), floor_y)
		$Mobs.add_child(sk)
		sk.get_node("Light").modulate.a = _lights_alpha
		Global.sceleton_count += 1

func _on_king_died() -> void:
	boss_state = Boss.DEFEATED
	_show_siege_text("Король скелетов повержен!")
	await get_tree().create_timer(5.0, false).timeout  # успеть собрать награду
	if show_story and player.alive:
		_show_story(Story.ENDING)

# Вызывается из manager.gd при загрузке сохранения
func restore_boss(new_state: int, saved_health: int, x: float) -> void:
	if is_instance_valid(king):
		king.queue_free()
	king = null
	boss_state = new_state
	var lair := get_node_or_null("House/MonsterHouse2")
	if boss_state == Boss.SLEEPING and (lair == null or lair.is_destroyed):
		boss_state = Boss.ALIVE  # сохранились между падением логова и выходом Короля
		x = siege_spawn_x - 700.0
	Signals.boss_health_changed.emit(0, 1)  # спрятать полосу босса
	if boss_state == Boss.ALIVE:
		_spawn_king(x, saved_health)
