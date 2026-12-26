extends Node2D

@export var morning_time = 60.0 ## Сколько длятся утро, день и вечер, каждый (сек)
@export var night_time: float = 90.0  ## Сколько длится ночь (сек)
@export var wave_pause: float = 20.0  ## Самая короткая передышка между двумя частями ночной волны (сек)
@export var skeleton_wave_count: int = 20  ## Скелетов в первую ночь осады
@export var skeleton_wave_growth: int = 10  ## На сколько больше скелетов каждую следующую ночь
@export var skeleton_wave_max: int = 60    ## Максимум скелетов за ночь
@export var siege_spawn_interval: float = 1.0 ## Пауза между скелетами волны (сек)
@export var siege_spawn_x: float = 5400.0  ## Откуда идёт волна (± от магазина)
@export var siege_speed: int = 110         ## Скорость скелетов волны
@export var boss_skeleton_limit: int = 20  ## Король не призывает свиту, если скелетов уже столько
@export var boss_skeleton_health: int = 10  ## Здоровье скелета из свиты: падает от первого-второго удара
@export var boss_skeleton_speed: int = 100   ## Скорость свиты (герой шагом 100, бегом 200)
@export_group("Войско Короля")
@export var horde_skeletons: int = 40      ## Скелетов вырывается после гибели Короля (на среднем уровне)
@export var horde_spiders: int = 30        ## И паучков
@export var horde_health: int = 15         ## Здоровье такого скелета: намного слабее обычного
@export var horde_speed: int = 130         ## Скорость
@export var horde_interval: float = 0.5    ## Пауза между вылетами из могилы (сек)
@export var horde_from_grave: int = 16     ## Столько вырывается из могилы, остальные выходят из-за краёв экрана
@export var horde_limit: int = 24          ## Больше живых сразу не бывает: погиб один — выходит следующий
@export_group("История")
@export var first_house_day: int = 4       ## В какой день находится первый Дом монстров
@export var first_house_health: int = 1100 ## Его здоровье
@export var lair_day: int = 7              ## Логово Короля появляется не раньше этого дня…
@export var lair_after_house: int = 3      ## …и не раньше, чем через столько дней после гибели первого дома
@export var shuffle_houses: bool = true    ## В каждой новой игре дом и логово случайно меняются сторонами
@export var lair_health: int = 2000        ## Здоровье логова
@export var wanderer_interval: float = 15.0 ## Пока домов нет, раз в столько секунд из чащи выходит скелет
@export var level_number: int = 1          ## Номер уровня: столько часов дня на ходиках в избе
@export var show_story: bool = true        ## Показывать страницы истории
@export var start_day: int = 1             ## Для проверки: начать сразу с этого дня
@export_range(0.0, 1.0, 0.05) var vignette: float = 0.7  ## Насколько темны края кадра
@export var show_lesson: bool = true       ## Урок перед первым днём, после заставки (UI/Story/lesson.gd)
@export var saving: bool = true            ## Можно ли сохраняться (в погоне за лавкой нельзя)
@export var near_trees: Array[float] = [-5400.0, -4050.0, -3400.0, -2650.0, -1950.0, -1050.0, 1000.0, 1700.0, 2700.0, 3350.0, 4050.0, 5400.0]  ## Размытые стволы у самой камеры (BG/near_trees.gd)
@export_group("Сложность")
@export var difficulty_start: float = 0.7  ## Сила врагов в первые дни (1.0 — обычная)
@export var difficulty_days: int = 2       ## Раз в сколько дней она растёт
@export var difficulty_step: float = 0.1   ## На сколько растёт, пока не дойдёт до обычной
@export var difficulty_late_step: float = 0.05 ## На сколько растёт после этого
@export var difficulty_max: float = 1.5    ## Предел
@export_group("")
@export var trade_distance: float = 200.0  ## На каком расстоянии от лавки можно торговать
@export var floor_y: float = 610.0        ## Y-координата пола для спавна скелетов
@export var world_edge_x: float = 5600.0  ## Граница мира по X
@export var edge_fade_start: float = 220.0 ## Дистанция начала затемнения
@export var night_dark: float = 0.9        ## Насколько темно ночью
@export var day_dark: float = 0.3          ## И днём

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
enum Boss {SLEEPING, ALIVE, DEFEATED, LAST_STAND}  # числа попадают в сохранения: новое — только в конец

const SHOP_VIEW := 700.0       # отсюда скелета уже видно, если стоять у лавки
const SECOND_WAVE_AT := 0.45   # через какую долю ночи подходит вторая часть волны

# Грибницы, чаща у домов и передний план расставлены в BG/decor.tscn (узел Decor)

const GOLD_SCENE := preload("res://Collect/gold.tscn")
const DIAMOND_SCENE := preload("res://Collect/diamond.tscn")
const RED_SCENE := preload("res://Collect/red_diamond.tscn")
const CHASE_END := 2200.0      # докуда Лукьян идёт за лавкой: на самом широком экране она скрывается у 1300
const CHASE_STEP := 110.0      # через сколько точек лежат кучки монет на этом пути
var skeleton_scene = preload("res://Mobs/skeleton.tscn")
var king_scene = preload("res://Mobs/skeleton_king.tscn")
var _defeated: bool = false
var _near_shop: bool = false
# Купленные улучшения (уровни) и значения без улучшений
var upgrades := {"sword": 0, "vitality": 0, "walls": 0, "magnet": 0, "slide": 0, "basket": 0, "reach": 0, "lightning": 0}
var _base_hero_health: int
var _base_shop_health: int
var shop_bonus: int = 0         # сколько здоровья лавка набрала за отбитые осады
var _base_magnet_time: float
var _base_slide_power: float
var _base_lightning_damage: float
var boss_state: int = Boss.SLEEPING
var wave_share: float = 1.0       # утренние грибы (Building/morning_treat.gd): сколько скелетов ночью
var health_share: float = 1.0     # и сколько здоровья у героя, 1 — как обычно
var _lair_x: float              # где логово, даже если оно уже разрушено
var king: SkeletonKing = null
var horde: KingHorde = null     # войско, которое вырвалось из павшего Короля
var skeleton_l_r: bool          # с какого края выйдет следующий скелет
var _siege_night: int = 0
var _siege_to_spawn: int = 0    # ещё не вышли на поле
var _second_wave: int = 0       # из них во второй части волны
var _siege_coming: bool = false # волна уже вышла, но ночь ещё не наступила
var _wave_resting: bool = false # передышка между частями волны
var sieges_won: int = 0         # отбитых осад: за них в лавке открываются уровни улучшений
var _siege_remaining: int = 0   # ещё не убиты (включая не вышедших)
var _siege_text: WoodLabel
var _siege_tween: Tween
var _lights_alpha: float = 1.0  # текущий modulate.a огней сущностей
var state = MORNING
var day_count: int        # день, который наступит со следующим утром
var current_day: int = 1  # день на экране
var story_stage: int = 0  # 0 — лавка, 1 — найден первый дом, 2 — проснулся Король
var house_fell_day: int = 0  # в какой день пал первый дом; 0 — ещё стоит
var houses_swapped: bool = false  # логово слева, а первый дом справа
var _mycelia := {}        # уже выросшие грибницы: место -> узел
var _story_wait: float = 0.0
var _wanderers: Timer
var _edge_warning: EdgeWarning
var _sky: ForestSky                # луна, солнце и лучи
var chasing: bool = false         # лавка ушла: Лукьян идёт за монетами до конца пути
var _purse := {"gold": 0, "diamond": 0, "red": 0}  # сколько было в кошельке, когда лавка встала
var cutscene: Cutscene = null     # идёт сюжетная сценка: сутки стоят, пауза и лавка недоступны
var owl := NightOwl.new()
var _hidden_ui: Array[CanvasLayer] = []
var _fades: Array[Tween] = []     # меняют свет к утру или к ночи

func _init() -> void:
	Tuning.apply(self, "game")

# Выполняется раньше _ready детей: счётчик не должен переживать перезапуск сцены
func _enter_tree() -> void:
	Global.sceleton_count = 0
	Gold.plenty = 1
	Tuning.testing = Tuning.from_day > 0
	if Tuning.testing:
		start_day = Tuning.from_day
		if start_day >= lair_day:
			house_fell_day = 1  # проверка с позднего дня: логово приходит сразу, первый дом тоже стоит
	else:
		Tuning.immortal = false
		Tuning.strong_shop = false
	if Global.load_on_start:
		Global.level = Levels.saved(Saves.chosen)  # раньше всего: от уровня зависит здоровье домов
	# Дома спят, пока не придёт их день
	$House/MonsterHouse.home_hearth = roundi(first_house_health * Balance.difficulty("boss"))
	$House/MonsterHouse2.home_hearth = roundi(lair_health * Balance.difficulty("boss"))
	$House/MonsterHouse2.royal = true
	_place_houses()
	for house in [$House/MonsterHouse, $House/MonsterHouse2]:
		house.dormant = true
	current_day = start_day
	_update_difficulty()

# В новой игре стороны выбирает случай, в сохранённой — как было (в старых сохранениях — как в сцене)
func _place_houses() -> void:
	if Global.load_on_start:
		var cfg := ConfigFile.new()
		cfg.load(Saves.chosen)
		houses_swapped = cfg.get_value("houses", "swapped", false)
	else:
		houses_swapped = shuffle_houses and randf() < 0.5
	if houses_swapped:
		var place: Vector2 = $House/MonsterHouse.position
		$House/MonsterHouse.position = $House/MonsterHouse2.position
		$House/MonsterHouse2.position = place
	_lair_x = $House/MonsterHouse2.position.x

func _input(event: InputEvent) -> void:
	if cutscene:
		return
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
	elif event.is_action_pressed("trade") and _near_shop and not _defeated and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open_trade()

func _toggle_pause() -> void:
	if _defeated:
		return
	get_tree().paused = !get_tree().paused
	pause_menu.save = $Manager._save_game if saving and not Tuning.testing else Callable()
	pause_menu.visible = get_tree().paused

func _ready() -> void:
	Vignette.add(self, vignette)
	NearTrees.add(self, near_trees)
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
	_base_magnet_time = player.magnet_time
	_base_slide_power = player.slide_power
	_base_lightning_damage = player.lightning_damage
	_base_hero_health = player.max_health
	_base_shop_health = Signals.shop.max_value_health
	if start_day > 1:  # проверка с середины игры: как будто все ночи отбиты
		shop_bonus = (start_day - 1) * Balance.SHOP_PER_SIEGE
		sieges_won = start_day - 1
		set_upgrades({})
		Signals.shop.repair(shop_bonus)
	if Tuning.testing:
		_give_upgrades(Tuning.from_upgrades)
	$UI.add_child(AdminMark.new())
	$UI.add_child(ComboBoard.new())
	Signals.shop_destroyed.connect(_on_shop_destroyed)
	_setup_siege()
	for house in get_tree().get_nodes_in_group("monster_houses"):
		register_house(house)
	_setup_wanderers()
	_plant_thickets()
	owl.game = self
	add_child(owl)
	if level_number == 1:
		showers = ForestRain.new()
		showers.game = self
		add_child(showers)
	var guide := Guide.new()
	guide.game = self
	$UI.add_child(guide)
	Diary.open(self)   # только пока играют из редактора
	if Global.only_lesson:   # «Обучение» в главном меню
		play_lesson.call_deferred()
	elif show_story and start_day == 1 and not Global.intro_seen and not $Manager.loading:
		Global.intro_seen = true
		timer.paused = true  # первое утро настанет после заставки
		_play_intro.call_deferred()

	
func _on_day_night_timeout() -> void:
## Машина состояний для перехода дня и ночи + счет прожитых дней
	match state:
		MORNING:
			timer.start(morning_time)  # ночь была длиннее
			var yesterday := current_day
			add_day_text()	# Переход Дня. Для выбора другого времени суток переместить
			day_text_play() # Переход Дня. Для выбора другого времени суток переместить
			day_count += 1	 # Переход Дня. Для выбора другого времени суток переместить
			morning_state()
			if current_day > yesterday:  # первая минута игры и загрузки — ещё прежний день
				$Manager.save_morning()
		EVENING:
			evening_state()
		NIGHT:
			timer.start(night_time)
			_begin_night()

	if state < 3:
		@warning_ignore("int_as_enum_without_cast")
		state += 1
	else:
		state = MORNING

## Ночь: волна уже вышла, рассвет ещё не начался. state — какая часть суток наступит СЛЕДУЮЩЕЙ
func is_night() -> bool:
	return state == MORNING

## Настоящая ночь, а не минута перед рассветом, с которой начинаются игра и загрузка
func deep_night() -> bool:
	return is_night() and _siege_night == current_day and not _siege_coming

func morning_state():
	_light_to(day_dark, morning_time)
	_tween_entity_lights(0.0, morning_time)
	_sky.morning(morning_time)

func evening_state():
	_light_to(night_dark, morning_time)
	_tween_entity_lights(1.0, morning_time)
	_sky.evening(morning_time)

func _light_to(energy: float, time: float) -> void:
	_fade().tween_property(light, "energy", energy, time)

# Рассвет и закат длятся минуту. Если ночь позвали раньше, их надо оборвать (skip_to_night)
func _fade() -> Tween:
	var tween := create_tween()
	_fades = _fades.filter(func(old): return old.is_valid())
	_fades.append(tween)
	return tween

func _tween_entity_lights(target_alpha: float, duration: float) -> void:
	_lights_alpha = target_alpha
	# Гасит/зажигает освещение обьектов
	for node in get_tree().get_nodes_in_group("entity_lights"):
		var t := _fade()
		t.tween_property(node, "modulate:a", target_alpha, duration)
	# Гасит/зажигает слои освещения в сцене BG (Background)
	for node in get_tree().get_nodes_in_group("bg_lights"):
		var t := _fade()
		t.tween_property(node, "modulate:a", target_alpha, duration)
func _process(delta: float) -> void:
	_update_sound()
	if cutscene:
		return
	if chasing:
		_update_chase()
		return
	if state == NIGHT and not _siege_coming and timer.time_left <= _walk_time():
		start_siege()  # вечер: выходят заранее, чтобы прийти к лавке с наступлением ночи
	_update_story(delta)
	_update_edge_fade()
	_update_shop_zone()

## Что ещё показать стрелками у края экрана: [узел, подпись]. У каждого уровня своё
func landmarks() -> Array:
	return []

# Музыка идёт за событиями: день, осада, Король. Вечером и ночью поют сверчки
var calm_music: String = "Музыка_день"
var siege_music: String = "Музыка_ночная_осада"

## Идёт бой с боссом: своя музыка, филин и лягушки притихли
func boss_fight() -> bool:
	return (is_instance_valid(king) and king.alive) or boss_state == Boss.LAST_STAND

func _update_sound() -> void:
	if cutscene:
		Sounds.music("")
	elif _defeated:
		Sounds.music("")
	elif boss_fight():
		Sounds.music("Музыка_Король")
	elif _siege_remaining > 0 and not _siege_coming:
		Sounds.music(siege_music)
	else:
		Sounds.music(calm_music)
	Sounds.ambient(night_voice())

var showers: ForestRain = null   # дождь на первом уровне; у болота погода своя

## Что слышно под музыкой: ночью сверчки, а в дождь — он
func night_voice() -> String:
	if showers and showers.rains():
		return "Дождь"
	return "Ночной_лес" if _lights_alpha > 0.5 else ""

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
	get_tree().call_group("mushrooms", "grow")
	day_text.text = Lang.t("День %d") % day_count
	day_nigth.text = str(day_count)
	_grow_mycelia()

# ─── История и сложность ─────────────────────────────────────────────────────

# Первые дни легче обычного, каждые difficulty_days дней враги крепнут,
# а после Balance.SLOW_AFTER_DAY — медленнее
func _update_difficulty() -> void:
	Global.day = current_day
	var steps := floori((Levels.growth_day(current_day) - 1.0) / difficulty_days)
	var to_normal := ceili((1.0 - difficulty_start) / difficulty_step - 0.001)
	if steps <= to_normal:
		Global.difficulty = minf(difficulty_start + steps * difficulty_step, 1.0)
	else:
		Global.difficulty = minf(1.0 + (steps - to_normal) * difficulty_late_step, difficulty_max)

# Логово ждёт, пока не падёт первый дом: два дома сразу не бомбят
func _stage_for_day(day: int) -> int:
	if house_fell_day > 0 and day >= maxi(lair_day, house_fell_day + lair_after_house):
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

func _show_story(pages: Array) -> StoryScreen:
	if get_tree().paused or _defeated or cutscene:
		return null
	get_tree().paused = true
	var screen := StoryScreen.new()
	screen.pages = pages
	screen.closed.connect(func(): get_tree().paused = false)
	add_child(screen)
	return screen

# ─── Сюжетные сценки ─────────────────────────────────────────────────────────

func _play_intro() -> void:
	var intro := IntroScene.new()
	intro.game = self
	intro.finished.connect(func():
		end_cutscene()
		if show_lesson:
			play_lesson()
		else:
			_begin_first_day())
	begin_cutscene(intro)

## Клавиши и удары: урок отдельно от игры, врагов и суток нет
func play_lesson() -> void:
	var lesson := Lesson.new()
	lesson.game = self
	lesson.finished.connect(func():
		if Global.only_lesson:
			Global.only_lesson = false
			get_tree().change_scene_to_file("res://UI/MainMenu/main.tscn")
			return
		end_cutscene()
		_begin_first_day())
	begin_cutscene(lesson)

func _begin_first_day() -> void:
	day_text_play()
	_show_story(Story.INTRO)

func _play_farewell() -> void:
	for money in _purse:
		_purse[money] = $UI/HUD.balance(money)
	var farewell := FarewellScene.new()
	farewell.game = self
	farewell.finished.connect(func():
		end_cutscene()
		begin_chase())
	begin_cutscene(farewell)

## Лавка скрылась за краем экрана. Сутки стоят, врагов нет, монеты лежат до конца пути — CHASE_END
func begin_chase() -> void:
	chasing = true
	saving = false
	_near_shop = false
	player.near_shop = false
	for t in [timer, timer_spavn, _wanderers]:
		t.paused = true
	Signals.shop.hide()
	Signals.shop.process_mode = Node.PROCESS_MODE_DISABLED
	$UI/HUD.hide_shop()
	for patch: Node2D in _mycelia.values():  # туман рассеялся
		patch.process_mode = Node.PROCESS_MODE_DISABLED
		var tween := create_tween()
		tween.tween_property(patch, "modulate:a", 0.0, 2.0)
		tween.tween_callback(patch.queue_free)
	_mycelia.clear()
	for piece in get_tree().get_nodes_in_group("loot"):
		if piece is Gold:
			piece.timer_set.stop()  # обронённое лавкой не исчезает
	var from: float = player.global_position.x + 350.0
	lay_coins(from, CHASE_END - 150.0, CHASE_STEP)
	for i in 3:  # два синих алмаза и последним красный
		var gem: Diamond = (RED_SCENE if i == 2 else DIAMOND_SCENE).instantiate()
		gem.lifetime = 100000.0
		gem.position = Vector2(lerpf(from, CHASE_END - 150.0, [0.3, 0.6, 0.9][i]), Gib.GROUND - 30.0)
		$Mobs.add_child(gem)

## Кучки монет вдоль дороги. Сами они не исчезают
func lay_coins(from: float, to: float, step: float = 230.0) -> void:
	var x := from
	while x < to:
		for i in randi_range(1, 3):
			_lay_coin(x + i * 34.0)
		x += step * randf_range(0.8, 1.2)

func _lay_coin(x: float) -> void:
	var coin: Gold = GOLD_SCENE.instantiate()
	coin.lifetime = 100000.0
	coin.add_to_group("road_coins")
	coin.position = Vector2(x, Gib.GROUND - 30.0)
	$Mobs.add_child(coin)

# В конце пути темнеет — и это уже дорога на следующий уровень. Собранное по пути герой уносит с собой
func _update_chase() -> void:
	if player.global_position.x > CHASE_END:
		for money in _purse:
			Global.road_loot[money] = $UI/HUD.balance(money) - _purse[money]
		Saves.keep_start(level_number)
		var leave := LeaveScene.new()
		leave.game = self
		begin_cutscene(leave)
		return
	edge_overlay.modulate.a = clampf(remap(world_edge_x + player.global_position.x, edge_fade_start, 0.0, 0.0, 1.0), 0.0, 1.0)

## Сценка идёт прямо в игре: сутки и волны стоят, интерфейс спрятан, герой идёт сам
func begin_cutscene(scene: Cutscene) -> void:
	cutscene = scene
	for t in [timer, timer_spavn, _wanderers]:
		t.paused = true
	player.state = player.MOVE
	player.puppet = true
	player.puppet_walk = 0.0
	_hidden_ui.clear()
	for layer: CanvasLayer in [$UI] + $UI.find_children("*", "CanvasLayer", true, false):
		if layer.visible:
			layer.visible = false
			_hidden_ui.append(layer)
	add_child(scene)

func end_cutscene() -> void:
	cutscene = null
	for t in [timer, timer_spavn, _wanderers]:
		t.paused = false
	player.puppet = false
	player.puppet_walk = 0.0
	for layer in _hidden_ui:
		layer.visible = true
	_hidden_ui.clear()

## Для сценок: наступает ночь (или день) за столько секунд
func set_night(night: bool, time: float) -> void:
	_light_to(night_dark if night else day_dark, time)
	_tween_entity_lights(1.0 if night else 0.0, time)
	if night:
		_sky.evening(time)
	else:
		_sky.morning(time, morning_time * 3.0)

# Вызывается из manager.gd при загрузке: день начинается с утра
func restore_day(day: int, stage: int) -> void:
	day_count = day
	add_day_text()
	story_stage = stage
	_awaken_houses()

# Сухие сосны и кусты вокруг обоих домов (BG/thicket.tscn, стоят в BG/decor.tscn).
# Растут сами по себе: чаща стоит и до появления дома, и после его гибели
func _plant_thickets() -> void:
	for thicket: Node2D in $Decor/Чаща.get_children():
		for house in [$House/MonsterHouse, $House/MonsterHouse2]:
			if house.royal and absf(house.position.x - thicket.position.x) < 1.0:
				thicket.scale.x = -1.0  # у логова отражена, чтобы чащи не были одинаковыми

## Своя цель вверху экрана вместо обычной; пусто — обычная (swamp.gd)
func own_goal() -> String:
	return "Лавка ушла, а монеты остались" if chasing else ""

## Места грибниц из BG/decor.tscn: [день, где по ширине]
func mycelium_spots() -> Array:
	return $Decor/Грибницы.get_children().map(func(spot: Node2D) -> Array: return [spot.day, spot.position.x])

# Каждая грибница вырастает утром своего дня и остаётся до конца игры
func _grow_mycelia() -> void:
	for spot in mycelium_spots():
		if current_day < spot[0] or _mycelia.has(spot[1]):
			continue
		var patch := Mycelium.new()
		patch.game = self
		patch.position = Vector2(spot[1], Gib.GROUND)
		_mycelia[spot[1]] = patch
		$House.add_child(patch)
		$House.move_child(patch, 0)  # позади домов и героя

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
	if house_works or _siege_remaining > 0 or boss_state in [Boss.ALIVE, Boss.LAST_STAND] or Global.sceleton_count >= 6:
		return
	_spawn_from_edge(80)

# ─── Ночная осада ────────────────────────────────────────────────────────────

func _setup_siege() -> void:
	timer_spavn.stop()
	timer_spavn.wait_time = siege_spawn_interval
	timer_spavn.timeout.connect(_on_siege_spawn_timeout)
	# Надпись в стиле "День N", но на всю ширину экрана и чуть ниже
	_siege_text = WoodLabel.new()
	_siege_text.letter_size = 56
	_siege_text.on_board = true
	_siege_text.max_width = 1000.0
	_siege_text.modulate.a = 0.0
	$UI.add_child(_siege_text)
	_siege_text.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_siege_text.grow_horizontal = Control.GROW_DIRECTION_BOTH  # длинная надпись остаётся посередине
	_siege_text.custom_minimum_size.y = 160.0
	_siege_text.position.y = 200.0

# Сколько волне идти от края леса, пока она не покажется у лавки
func _walk_time() -> float:
	return (siege_spawn_x - SHOP_VIEW) / siege_speed

## Через сколько секунд на краю леса появятся скелеты ночной волны. Ночью и утром — ещё не скоро
func siege_in() -> float:
	var evening: float = maxf(morning_time - _walk_time(), 0.0)
	match state:
		EVENING: return timer.time_left + evening
		NIGHT:   return maxf(timer.time_left - _walk_time(), 0.0)
	return INF

# Ночь наступила, первые скелеты уже у лавки
func _begin_night() -> void:
	if not _siege_coming:
		start_siege()
	_siege_coming = false
	_show_siege_text(Lang.t("Ночь %d: скелеты идут!") % _siege_night)
	player.recharge_laser()
	if current_day > 1:
		get_tree().create_timer(randf_range(15.0, night_time * 0.6), false).timeout.connect(_shop_stretches)

# Намёк на финал: раз за ночь лавка привстаёт на курьи ножки, но только у героя на глазах
func _shop_stretches() -> void:
	if not is_night() or cutscene or _defeated:
		return
	if absf(player.global_position.x - Signals.shop.global_position.x) > 600.0:
		get_tree().create_timer(5.0, false).timeout.connect(_shop_stretches)
		return
	Signals.shop.stretch()

## Запускает волну: половина сразу, половина после передышки. Недобитые с прошлой ночи остаются в счёте.
func start_siege() -> void:
	_siege_night = current_day
	var growth := roundi((Levels.growth_day(_siege_night) - 1.0) * skeleton_wave_growth)
	var count := mini(skeleton_wave_count + growth, skeleton_wave_max)
	count = maxi(roundi(count * Global.difficulty * Balance.difficulty("wave") * wave_share), 1)
	_siege_to_spawn += count
	_second_wave = floori(count / 2.0)
	_siege_remaining += count
	_siege_coming = true
	_wave_resting = false
	timer_spavn.start(siege_spawn_interval)

func _on_siege_spawn_timeout() -> void:
	if _siege_to_spawn > 0:
		_siege_to_spawn -= 1
		_spawn_siege_skeleton()
	if _siege_to_spawn == 0:
		timer_spavn.stop()
	elif _siege_to_spawn == _second_wave:  # первая половина вышла
		# Вторая часть приходит ближе к середине ночи, даже если волна маленькая
		var first_part := (_siege_to_spawn - 1) * siege_spawn_interval
		_second_wave = 0
		timer_spavn.start(maxf(wave_pause, night_time * SECOND_WAVE_AT - first_part))
		_wave_resting = true
	elif _wave_resting:  # передышка кончилась, этот скелет — первый из второй половины
		_wave_resting = false
		timer_spavn.start(siege_spawn_interval)
		get_tree().create_timer(_walk_time(), false).timeout.connect(_announce_second_wave)

# Надпись — когда вторая часть дошла до лавки, а не когда вышла
func _announce_second_wave() -> void:
	if _siege_remaining > 0 and is_night():
		_show_siege_text("Вторая волна!")

func _spawn_siege_skeleton() -> void:
	_spawn_from_edge(siege_speed).died.connect(_on_siege_skeleton_died)

func _spawn_from_edge(walk_speed: int) -> Node2D:
	var sk = skeleton_scene.instantiate()
	sk.speed = walk_speed
	sk.from_ground = true
	sk.position = Vector2(siege_spawn_x if skeleton_l_r else -siege_spawn_x, floor_y)
	skeleton_l_r = not skeleton_l_r
	$Mobs.add_child(sk)
	sk.get_node("Light").modulate.a = _lights_alpha
	Global.sceleton_count += 1
	return sk

func _on_siege_skeleton_died() -> void:
	_siege_remaining -= 1
	if _siege_remaining == 0:
		var gold := Balance.SIEGE_GOLD * _siege_night
		Signals.gold_changed.emit(gold)
		Signals.diamond_changed.emit(Balance.SIEGE_DIAMONDS)
		Signals.red_changed.emit(Balance.SIEGE_RED)
		shop_bonus += Balance.SHOP_PER_SIEGE
		sieges_won += 1
		player.rig.face.triumph()
		set_upgrades({})
		Signals.shop.repair(Balance.SHOP_PER_SIEGE)
		_show_siege_text(Lang.t("Осада отбита!\n+%d 💰   +%d 💎   +%d ♦️   +%d 🏠") % [gold, Balance.SIEGE_DIAMONDS, Balance.SIEGE_RED, Balance.SHOP_PER_SIEGE]
			+ (Lang.t("\nВ лавке открыт %d-й уровень улучшений") % Balance.open_level(sieges_won) if sieges_won in Balance.SIEGES_FOR_LEVEL else ""))

func _show_siege_text(text: String) -> void:
	_siege_text.text = text
	if _siege_tween:
		_siege_tween.kill()  # новая надпись вытесняет прежнюю
	_siege_tween = _siege_text.create_tween()
	_siege_tween.tween_property(_siege_text, "modulate:a", 1.0, 0.7)
	_siege_tween.tween_interval(2.0)
	_siege_tween.tween_property(_siege_text, "modulate:a", 0.0, 1.0)

# ─── Торговля ────────────────────────────────────────────────────────────────

func _update_shop_zone() -> void:
	var near: bool = abs(player.global_position.x - Signals.shop.global_position.x) <= trade_distance and shop_open()
	if near and not _near_shop:
		$UI/HUD.hint(shop_hint())
	_near_shop = near
	player.near_shop = near  # возле лавки герой лечится быстрее

func shop_hint() -> String:
	return "[F] — торговать в лавке"

## На ходу лавка не торгует
func shop_open() -> bool:
	return true

func open_trade() -> void:
	get_tree().paused = true
	var screen := TradeScreen.new()
	screen.game = self
	screen.hud = $UI/HUD
	screen.closed.connect(func(): get_tree().paused = false)
	add_child(screen)

# Пересчитывает характеристики из уровней. Используется при покупке и при загрузке
func set_upgrades(levels: Dictionary) -> void:
	upgrades.merge(levels, true)  # в старых сохранениях нет новых улучшений
	player.sword_bonus = Balance.gain("sword", upgrades["sword"])
	player.max_health = roundi((_base_hero_health + Balance.gain("vitality", upgrades["vitality"])) * health_share)
	Signals.shop.max_value_health = _base_shop_health + shop_bonus + Balance.gain("walls", upgrades["walls"])
	Signals.shop.visual.set_level(upgrades["walls"])  # крепче — значит наряднее
	player.slide_power = minf(_base_slide_power + Balance.gain("slide", upgrades["slide"]), 1.0)
	player.lightning_damage = minf(_base_lightning_damage + Balance.gain("lightning", upgrades["lightning"]), 1.0)
	player.extra_balls = Balance.gain("basket", upgrades["basket"])
	player.ball_reach = 1.0 + Balance.gain("reach", upgrades["reach"])
	player.magnet_time = _base_magnet_time + Balance.gain("magnet", upgrades["magnet"])
	$UI/HUD.healt_recarge()  # новые максимумы полос
	Signals.player_health_changed.emit(player.health)

# ─── Поражение ───────────────────────────────────────────────────────────────

func _on_shop_destroyed() -> void:
	_defeated = true
	Sounds.music("")  # тишина: игра на паузе, _process уже не сработает
	Sounds.ui("Лавка_разрушена")
	get_tree().paused = true
	var screen := DefeatScreen.new()
	screen.has_save = saving and Saves.any()
	screen.days = int(day_nigth.text)
	screen.killed = $UI/HUD.killed_count
	screen.king_fallen = boss_state == Boss.LAST_STAND
	add_child(screen)

# ─── Босс: Король скелетов ───────────────────────────────────────────────────

func register_house(house: Node2D) -> void:
	house.destroyed.connect(_on_house_destroyed)

func _on_house_destroyed(house: Node2D) -> void:
	_give_moon_gift(house)
	if not house.royal and house_fell_day == 0:
		house_fell_day = current_day
	if boss_state != Boss.SLEEPING:
		return
	var spawn_x := house.global_position.x
	var royal: bool = house.royal  # пока ждём, дом исчезнет
	if royal:
		boss_state = Boss.ALIVE
	await get_tree().create_timer(HouseFall.AGONY + 0.5, false).timeout  # надпись не должна закрывать взрыв
	if not royal:
		_show_siege_text("Дом пал...\nЧто-то шевелится под землёй")
		return
	_show_siege_text("Король скелетов вышел на бой!")
	await get_tree().create_timer(2.0, false).timeout
	# За это время могли загрузить сохранение
	if boss_state == Boss.ALIVE and not is_instance_valid(king):
		_spawn_king(spawn_x)
		$Manager.save_king()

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
			_show_siege_text("Дар Лунного Шара:\nлазер [E]!" if player.lightning_gift else "Дар Лунного Шара:\nлазер [E] и молния [W]!"))
	add_child(shard)
	shard.global_position = house.global_position + house.heart_at  # сердце в дереве

func _spawn_king(x: float, saved_health: int = 0) -> void:
	king = king_scene.instantiate()
	king.king_health = roundi(king.king_health * Balance.difficulty("boss"))
	king.damage = roundi(king.damage * Balance.difficulty("king_damage"))
	king.stomp_damage = roundi(king.stomp_damage * Balance.difficulty("king_damage"))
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
		sk.hunter = true
		sk.max_health = boss_skeleton_health
		sk.speed = boss_skeleton_speed
		sk.gold_coin_count = 1
		sk.rise_time = 0.8 + i * 0.12
		sk.position = Vector2(_grave_x(from.x, i), floor_y)
		$Mobs.add_child(sk)
		sk.get_node("Light").modulate.a = _lights_alpha
		Global.sceleton_count += 1
		Juice.ground(GroundFx.BOLT, from + Vector2(0, -110), 9.0, Juice.GRAVE, 0.4, sk.position + Vector2(0, 35))

# Могилы по очереди слева и справа от Короля, всё дальше. Прямо под героем не открываются
func _grave_x(center: float, number: int) -> float:
	var side := 1.0 if number % 2 == 0 else -1.0
	var x := center + side * (90.0 + floorf(number / 2.0) * 65.0 + randf_range(-15.0, 15.0))
	var gap: float = x - player.global_position.x
	if absf(gap) < 80.0:
		x = player.global_position.x + 80.0 * (1.0 if gap >= 0.0 else -1.0)
	return clampf(x, -world_edge_x + 100.0, world_edge_x - 100.0)

func _on_king_died() -> void:
	player.rig.face.triumph()
	_show_siege_text("Король пал!\nНо его войско рвётся к лавке")
	_release_horde(king.global_position.x)
	$Manager.save_horde()

# Победа — только когда лавка выстоит: разрушат её сейчас, и это обычное поражение.
# Числа заданы при загрузке сохранения: столько ещё не было убито
func _release_horde(x: float, skeletons: int = -1, spiders: int = -1) -> void:
	boss_state = Boss.LAST_STAND
	player.recharge_laser()
	horde = KingHorde.new()
	horde.game = self
	horde.grave_x = x
	horde.interval = horde_interval
	horde.from_grave = horde_from_grave
	horde.limit = horde_limit
	horde.skeletons = skeletons if skeletons >= 0 else roundi(horde_skeletons * Balance.difficulty("wave"))
	horde.spiders = spiders if spiders >= 0 else roundi(horde_spiders * Balance.difficulty("wave"))
	horde.finished.connect(_on_horde_finished)
	add_child(horde)

func _on_horde_finished() -> void:
	boss_state = Boss.DEFEATED
	Global.road_loot = {}
	Saves.keep_start(level_number)   # пройден: дальше можно начать со следующего
	player.rig.face.triumph()
	_show_siege_text("Войско Короля разбито!\nЛавка выстояла")
	await get_tree().create_timer(4.0, false).timeout
	if show_story and player.alive:
		var screen := _show_story(Story.ENDING)
		if screen:
			screen.closed.connect(func():
				if screen.choice == 0:
					_play_farewell.call_deferred()
				else:
					$UI/HUD.hint("В лавке открылся обмен: кости на золото и красные алмазы ⚖"))

## Что ещё запомнить про этот уровень и как вернуть: у болота своё (swamp.gd)
func save_own(_cfg: ConfigFile) -> void:
	pass

func load_own(_cfg: ConfigFile) -> void:
	pass

# Вызывается из manager.gd при загрузке сохранения
func restore_boss(new_state: int, saved_health: int, x: float, horde_left := Vector2i(-1, -1)) -> void:
	if is_instance_valid(king):
		king.queue_free()
	king = null
	boss_state = new_state
	var lair := get_node_or_null("House/MonsterHouse2")
	if boss_state == Boss.SLEEPING and (lair == null or lair.is_destroyed):
		boss_state = Boss.ALIVE  # сохранились между падением логова и выходом Короля
		x = _lair_x
	if is_instance_valid(horde):
		horde.queue_free()
	horde = null
	Signals.boss_health_changed.emit(0, 1)  # спрятать полосу босса
	if boss_state == Boss.ALIVE:
		_spawn_king(x, saved_health)
	elif boss_state == Boss.LAST_STAND:
		_release_horde(x, horde_left.x, horde_left.y)

# ─── Админская панель (UI/Admin/admin_screen.gd) ─────────────────────────────

## Утвердили новые числа: здесь то, что считается из нескольких
func retune() -> void:
	_base_hero_health = Tuning.now("hero.max_health")
	_base_slide_power = Tuning.now("hero.slide_power") / 100.0
	_base_lightning_damage = Tuning.now("hero.lightning_damage") / 100.0
	_base_magnet_time = Tuning.now("hero.magnet_time")
	_base_shop_health = Balance.SHOP_HEALTH
	_wanderers.wait_time = wanderer_interval
	set_upgrades({})
	player.health = mini(player.health, player.max_health)
	Signals.player_health_changed.emit(player.health)
	Signals.shop.health = mini(Signals.shop.health, Signals.shop.max_value_health)
	get_tree().call_group("mushrooms", "grow")
	for royal in [false, true]:
		var full := roundi((lair_health if royal else first_house_health) * Balance.difficulty("boss"))
		$Manager.resize_house(royal, full)
		for house in get_tree().get_nodes_in_group("monster_houses"):
			if house.royal == royal:
				house.resize(full)

func _give_upgrades(level: int) -> void:
	var levels := {}
	for id in upgrades:
		levels[id] = level
	set_upgrades(levels)
	player.health = player.max_health
	Signals.player_health_changed.emit(player.health)
	Signals.shop.repair(Signals.shop.max_value_health)

## Ночь сразу, не дожидаясь вечера. false — она и так идёт
func skip_to_night() -> bool:
	if is_night():
		return false
	for tween in _fades:
		tween.kill()
	_fades.clear()
	set_night(true, 2.0)
	state = NIGHT
	_on_day_night_timeout()
	return true

## Король выходит рядом с героем, как будто логово уже пало. false — он уже был
func call_king() -> bool:
	if boss_state != Boss.SLEEPING:
		return false
	var lair := get_node_or_null("House/MonsterHouse2")
	if lair and not lair.is_destroyed:
		lair.collapse()
	story_stage = 2
	boss_state = Boss.ALIVE
	if not player.laser_unlocked:
		player.unlock_laser()
		player.notify_laser()
	var side := -1.0 if player.global_position.x > 0.0 else 1.0
	_spawn_king(player.global_position.x + side * 900.0)
	_show_siege_text("Король скелетов вышел на бой!")
	return true
