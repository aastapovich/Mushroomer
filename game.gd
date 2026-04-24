extends Node2D

@export var morning_time = 60.0 ## Время перехода утро/день/вечер/ночь
@export var skeleton_wave_count: int = 10  ## Скелетов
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


var skeleton_scene = preload("res://Mobs/skeleton.tscn")
var skeleton_count: int
var skeleton_l_r: bool
var _lights_alpha: float = 1.0  # текущий modulate.a огней сущностей
var state = MORNING
var day_count: int

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()

func _toggle_pause() -> void:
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
	day_count = 1
	add_day_text()
	day_text_play()
	timer.wait_time = morning_time
	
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

	if state < 3:
		@warning_ignore("int_as_enum_without_cast")
		state += 1
	else:
		state = MORNING

func morning_state():
	var tween = get_tree().create_tween()
	tween.tween_property(light, "energy", 0.1, morning_time)
	_tween_entity_lights(0.0, morning_time)

func evening_state():
	var tween = get_tree().create_tween()
	tween.tween_property(light, "energy", 0.9, morning_time)
	_tween_entity_lights(1.0, morning_time)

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
func _process(_delta: float) -> void:
	_update_edge_fade()

func _update_edge_fade() -> void:
	if not player:
		return
	var dist = world_edge_x - abs(player.global_position.x)
	var alpha = clamp(remap(dist, edge_fade_start, 0.0, 0.0, 1.0), 0.0, 1.0)
	edge_overlay.modulate.a = alpha

func day_text_play():
	animate_play.play("Day_text_fade")

func add_day_text():
	day_text.text = "День " + str(day_count)
	day_nigth.text = str(day_count)
	

#func _on_timer_spavn_timeout() -> void:
	#if skeleton_count % 2 == 0:
		#_spawn_skeleton(-4630.0)
		#skeleton_l_r = false
	#else :
		#_spawn_skeleton( 4630.0)
		#skeleton_l_r = true
	#skeleton_count += 1
#
#func _spawn_skeleton(x: float) -> void:
	#if skeleton_count < skeleton_wave_count:
		#var sk = skeleton_scene.instantiate()
		#add_child(sk)
		## Проверяем, чтобы спавн не был слишком близко к Герою
		#if abs(player.global_position.x - x) < 200:
			#if skeleton_l_r:  # Правый спавн
				#x = player.global_position.x - 200
			#else:  # Левый спавн
				#x = player.global_position.x + 200
		#sk.global_position = Vector2(x, floor_y)
		#if sk.has_node("Light"): # Проверяет состояние освещённости Мира и ставит правильные параметры для Моба
			#sk.get_node("Light").modulate.a = _lights_alpha
