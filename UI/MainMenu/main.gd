extends Node2D

const GROUND := 668.0      # земля на экране
const ZOOM := 2.2          # герой и гриб крупнее, чем в игре
const HEROES := 420.0      # на сколько герой и гриб отстоят от середины
const HEROES_APART := 510.0  # то же, пока открыты настройки: их плашка шире досок меню

var bg_scroll = preload("res://BG/bg.tscn")
var _figures: Array[Node2D] = []  # герой и гриб

func _ready() -> void:
	var bg = bg_scroll.instantiate()
	add_child(bg)
	_dress_up()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Сюда же попадаем после гибели героя: первым делом хочется вернуться к сохранению
	var saved := Saves.any()
	$CanvasLayer/Load.disabled = not saved
	($CanvasLayer/Load if saved else $CanvasLayer/Start).grab_focus()
	Sounds.music("Музыка_день")
	Sounds.ambient("")

# ─── Вид ─────────────────────────────────────────────────────────────────────

# Под вывеской по сторонам стоят живые герой и гриб, вокруг летают светлячки
func _dress_up() -> void:
	var scene := CanvasLayer.new()
	scene.layer = 0  # под меню; остаётся на месте, когда поверх открыт другой экран
	add_child(scene)
	var figures := Node2D.new()
	scene.add_child(figures)
	_add_figure(figures, preload("res://Player/player.tscn"), -HEROES, 1.0)
	_add_figure(figures, preload("res://Mobs/mushroom.tscn"), HEROES, -1.0)
	$CanvasLayer.visibility_changed.connect(func():
		if $CanvasLayer.visible:
			_spread(HEROES))  # вернулись в меню
	# На высоком экране лишнее место — небо: вывеска, фигуры и лес стоят у нижнего края
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	var keep_place := func():
		var extra: Vector2 = Global.extra_view()
		figures.position = Vector2(get_viewport_rect().size.x / 2.0, extra.y)
		$CanvasLayer.offset.y = extra.y
		camera.position.y = -extra.y
	keep_place.call()
	get_viewport().size_changed.connect(keep_place)
	scene.add_child(Fireflies.new())
	$CanvasLayer/Title.caps = [5, 6] as Array[int]
	$CanvasLayer/Title.vines = true
	var sign := WoodSign.new()
	sign.ground = GROUND + 12.0
	sign.lush = true
	sign.setup($CanvasLayer/Title, $CanvasLayer)
	$CanvasLayer.add_child(sign)
	$CanvasLayer.move_child(sign, 0)

# Только внешний вид: без своих скриптов фигура стоит и дышит
func _add_figure(parent: Node, scene: PackedScene, x: float, side: float) -> void:
	var figure := scene.instantiate()
	figure.set_script(null)
	for extra in figure.find_children("*", "", true, false):
		if not is_instance_valid(extra):
			continue  # ушёл вместе с родителем
		if extra.name == "Mob_health":
			extra.free()
		elif extra is Area2D:
			extra.monitoring = false
			extra.monitorable = false
		elif extra is Camera2D:
			extra.enabled = false
		elif extra is Light2D or extra is LightOccluder2D:
			extra.hide()  # их двигает скрипт гриба: спрятать можно, убрать нельзя
	figure.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(figure)
	figure.position = Vector2(x, GROUND + 12.0 - 26.0 * ZOOM)
	figure.scale = Vector2(side, 1.0) * ZOOM
	figure.modulate = Color.WHITE
	figure.get_node("AnimatedSprite2D").modulate = Color.WHITE
	figure.get_node("AnimationPlayer").play("Idle")
	_figures.append(figure)

# Расставить героя и гриб по сторонам от плашки
func _spread(apart: float) -> void:
	_figures[0].position.x = -apart
	_figures[1].position.x = apart

# ─── Кнопки ──────────────────────────────────────────────────────────────────

func _on_load_pressed() -> void:
	LoadScreen.open(self, $CanvasLayer, $CanvasLayer/Load)

func _on_settings_pressed() -> void:
	SettingsScreen.open(self, $CanvasLayer, $CanvasLayer/Settings)
	_spread(HEROES_APART)

func _on_controls_pressed() -> void:
	StoryScreen.open(self, $CanvasLayer, $CanvasLayer/Controls, Story.CONTROLS)

func _on_about_pressed() -> void:
	StoryScreen.open(self, $CanvasLayer, $CanvasLayer/About, Story.about())

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_start_pressed() -> void:
	LevelScreen.open(self, $CanvasLayer, $CanvasLayer/Start).chosen.connect(_start)

func _start() -> void:
	Global.intro_seen = false
	Global.learned.clear()
	Tuning.from_day = 0
	get_tree().change_scene_to_file("res://game.tscn")
