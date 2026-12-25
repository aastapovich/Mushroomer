class_name MorningScreen
extends CanvasLayer
## «Гриб на сегодня»: камера подъезжает к лавке, на прилавке поднос, избушка косится на выбранный гриб.
## Открывается на G у лавки (Building/morning_treat.gd), игра при этом на паузе.

signal closed

const ZOOM := 1.45
const SHOP_AT := Vector2(-310.0, 26.0)   # земля под лавкой: от середины экрана и от нижнего края
const BOARD_AT := Vector2(298.0, 44.0)   # вывеска: от середины и от верхнего края
const GROUND_Y := 662.0                  # лавка стоит здесь
const COME := 0.4

static var _last: int = 1                # на каком грибе остановились в прошлый раз

var treat: MorningTreat
var game: Node
var _box := VBoxContainer.new()
var _sign := WoodSign.new()
var _name: Label
var _gives: Label
var _takes: Label
var _camera := Camera2D.new()
var _hidden: Array[CanvasLayer] = []
var _busy: bool = true         # камера едет или гриб летит
var _index: int = -1

func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	Signals.shop.visual.process_mode = Node.PROCESS_MODE_ALWAYS   # лавочник, поднос и глаз живут и на паузе
	for screen: CanvasLayer in [game.get_node("UI")] + game.get_node("UI").find_children("*", "CanvasLayer", true, false):
		if screen.visible:
			_hidden.append(screen)
			screen.visible = false
	_build()
	get_viewport().size_changed.connect(_place)
	_choose(_last, false)
	_come()

func _build() -> void:
	_box.add_theme_constant_override("separation", 20)
	var title := WoodLabel.new()
	title.letter_size = 35
	title.on_board = true
	title.tilt = -1.3
	title.text = "Гриб на сегодня"
	_sign.setup(title, _box)
	add_child(_sign)
	add_child(_box)
	_box.add_child(title)
	var paper := WoodPaper.new()
	paper.custom_minimum_size = Vector2(400, 0)
	_box.add_child(paper)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	paper.add_child(lines)
	_name = Wood.text(lines, " ", 34, Wood.RED_INK)
	_name.add_theme_font_override("font", Wood.TITLE_FONT)
	_gives = Wood.text(lines, " ", 24, Wood.INK)
	_takes = Wood.text(lines, " ", 21, Wood.INK)
	Wood.text(lines, "←  другой гриб  →", 19, Color(Wood.INK, 0.6))
	var eat := Wood.button(_box, "Съесть самому", 30, Vector2(330, 56))
	eat.pressed.connect(_take.bind(false))
	Wood.button(_box, "Угостить избушку", 30, Vector2(330, 56)).pressed.connect(_take.bind(true))
	var hint := Wood.text(_box, "Сытая избушка ночью пинает скелетов", 19)
	hint.add_theme_font_override("font", Wood.TEXT_FONT)
	hint.add_theme_color_override("font_outline_color", Wood.DARK)
	hint.add_theme_constant_override("outline_size", 6)
	Wood.button(_box, "Не сегодня  [Esc]", 22, Vector2(200, 42)).pressed.connect(_leave)
	eat.grab_focus()

# Экран бывает больше 1280×720: всё держится за его середину и низ
func _place() -> void:
	var view := get_viewport().get_visible_rect().size
	_box.size = Vector2(maxf(_box.size.x, _box.get_combined_minimum_size().x), 0.0)
	_box.position = Vector2(view.x / 2.0 + BOARD_AT.x - _box.size.x / 2.0, BOARD_AT.y + (view.y - 720.0) * 0.45)
	_sign.ground = view.y - 20.0

func _aim() -> Vector2:
	var view := get_viewport().get_visible_rect().size
	return Vector2(Signals.shop.global_position.x, GROUND_Y) - Vector2(SHOP_AT.x, view.y / 2.0 - SHOP_AT.y) / ZOOM

func _come() -> void:
	var from := get_viewport().get_camera_2d()
	_camera.position = from.get_screen_center_position() if from else _aim()
	game.add_child(_camera)
	_camera.make_current()
	_box.modulate.a = 0.0
	_sign.modulate.a = 0.0
	await get_tree().process_frame
	_place()
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "position", _aim(), COME)
	tween.tween_property(_camera, "zoom", Vector2.ONE * ZOOM, COME)
	for part in [_box, _sign]:
		tween.tween_property(part, "modulate:a", 1.0, 0.25).set_delay(COME * 0.6)
	await tween.finished
	_busy = false

func _choose(index: int, sound := true) -> void:
	_index = posmod(index, MorningTray.ORDER.size())
	_last = _index
	var about: Dictionary = MorningTreat.KINDS[MorningTray.ORDER[_index]]
	_name.text = about["name"]
	_gives.text = about["gives"]
	_takes.text = about["takes"]
	treat.tray.chosen = _index
	treat.eye.mood = HutEye.Mood.OPEN
	if sound:
		Sounds.ui("Кнопка_выбор")

func _process(_delta: float) -> void:
	if treat.eye.mood == HutEye.Mood.OPEN:
		treat.eye.target = treat.tray.spot(_index)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	if _busy:
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	var step := 0
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("mushrooms"):
		get_viewport().set_input_as_handled()
		_leave()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("left"):
		step = -1
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("right"):
		step = 1
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = game.get_canvas_transform().affine_inverse() * event.position   # щёлкнули по грибу на подносе
		for i in MorningTray.ORDER.size():
			if at.distance_to(treat.tray.spot(i)) < 26.0:
				get_viewport().set_input_as_handled()
				_choose(i)
	if step != 0:
		get_viewport().set_input_as_handled()
		_choose(_index + step)

func _take(to_hut: bool) -> void:
	if _busy:
		return
	_busy = true
	_fade_boards()
	Sounds.play("Корзина_бросок", Signals.shop.global_position)
	var hero = Signals.player
	await treat.tray.fly(_index, treat.eye.to_global(Vector2(0.0, -22.0)) if to_hut else Vector2(hero.global_position.x, hero.rig.to_global(HeroRig.AIM).y))
	Sounds.ui("Сердечко")
	if to_hut:
		treat.eye.mood = HutEye.Mood.HAPPY
		Sounds.play("Лавка_скрип", Signals.shop.global_position, 0.0, 1.35)
	else:
		treat.eye.mood = HutEye.Mood.SHUT
	treat.tray.out = false
	treat.take(MorningTray.ORDER[_index], to_hut)
	await get_tree().create_timer(0.9).timeout
	_go_back()

func _leave() -> void:
	if _busy:
		return
	_busy = true
	_fade_boards()
	_go_back()

func _fade_boards() -> void:
	var tween := create_tween().set_parallel(true)
	for part in [_box, _sign]:
		tween.tween_property(part, "modulate:a", 0.0, 0.2)

func _go_back() -> void:
	var own: Camera2D = Signals.player.get_node("Camera2D")
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "position", own.get_screen_center_position(), COME)
	tween.tween_property(_camera, "zoom", own.zoom, COME)
	await tween.finished
	own.make_current()
	_camera.queue_free()
	treat.tray.chosen = -1
	Signals.shop.visual.process_mode = Node.PROCESS_MODE_INHERIT
	for screen in _hidden:
		screen.visible = true
	closed.emit()
	queue_free()
