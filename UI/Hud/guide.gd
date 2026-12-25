class_name Guide
extends Control
## Ориентиры: вверху слева — что делать сейчас и сколько до ночи,
## по краям экрана — стрелки к лавке, домам и Королю, пока их не видно.
## Дорогу к дому показываем, только когда герой сам нашёл его сердце.

const GOLD := Color(1.0, 0.85, 0.4)
const PALE := Color(0.85, 0.9, 0.95)
const ALARM := Color(1.0, 0.3, 0.22)
const OUTLINE := Color(0.02, 0.03, 0.06, 0.9)
const PIXELS_IN_METER := 50.0
const ALARM_TIME := 2.0        # сколько секунд мигает стрелка после удара по лавке
const HURRY_TIME := 30.0       # за сколько секунд до ночи звать к лавке
const NEAR_HOUSE := 900.0      # отсюда напоминаем, что бить
const ARROW_Y := 400.0
const ARROW_STEP := 42.0

var game: Node2D
var _goal: Label
var _time: Label
var _tween: Tween
var _arrows: Array[Dictionary] = []
var _shop_health: int = 0
var _alarm: float = 0.0
var _clock: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_goal = _add_label(22, GOLD, 32.0)
	_time = _add_label(17, PALE, 62.0)
	_shop_health = Signals.shop.health
	Signals.shop_health_progress.connect(_on_shop_health)

# На паузе (меню, торговля, история) ориентиры не мешают читать
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		hide()
	elif what == NOTIFICATION_UNPAUSED:
		show()

func _add_label(font_size: int, color: Color, y: float) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", 6)
	label.position = Vector2(10.0, y)
	add_child(label)
	return label

func _on_shop_health(value: int) -> void:
	if value < _shop_health and _clock > 1.0:  # не при загрузке сохранения
		_alarm = ALARM_TIME
	_shop_health = value

func _process(delta: float) -> void:
	_clock += delta
	if _clock < 0.2:
		return  # утро первого дня ещё не началось
	_alarm = maxf(_alarm - delta, 0.0)
	var houses := get_tree().get_nodes_in_group("monster_houses").filter(
		func(h): return not h.dormant and not h.is_destroyed)
	houses.sort_custom(func(a, b): return not a.royal and b.royal)  # сначала дом, потом логово
	_show_goal(_find_goal(houses))
	_update_time()
	_update_arrows(houses)

# ─── Цель ────────────────────────────────────────────────────────────────────

func _find_goal(houses: Array) -> String:
	var own: String = game.own_goal()
	if own != "":
		return own
	if game.boss_state == game.Boss.ALIVE:
		return "Победи Короля скелетов!"
	if game.boss_state == game.Boss.LAST_STAND:
		return "Последний бой: не дай разрушить лавку!"
	if game._siege_coming:
		return "Скелеты уже вышли. Скорее к лавке!"
	if game._siege_remaining > 0:
		return "Защити лавку от скелетов"
	if not houses.is_empty():
		var house: Node2D = houses[0]
		var away: float = house.global_position.x + house.heart_at.x - game.player.global_position.x
		if not house.heart_found:
			return "Дом палкой не возьмёшь. Осмотри всё вокруг" if _edge_side(house) == 0 else "Обследуй лес: монстры откуда-то приходят"
		if absf(away) < NEAR_HOUSE:
			return "Бей дерево возле дома: в нём его сердце"
		# Только намёк: где искать, игрок вспоминает сам
		return "Король просыпается. Его логово где-то в чаще" if house.royal else "Дом монстров ещё дышит. Где-то в чаще бьётся его сердце"
	if game.boss_state == game.Boss.DEFEATED:
		return "Лес спасён! Защищай лавку дальше"
	if game.is_night():
		return "Доживи до рассвета"
	return "Готовься к ночи: собирай монеты и кости"

func _show_goal(text: String) -> void:
	if _goal.text == text:
		return
	_goal.text = text
	if _tween:
		_tween.kill()
	_goal.modulate = Color(2.0, 2.0, 2.0)  # новая цель вспыхивает
	_tween = create_tween()
	_tween.tween_property(_goal, "modulate", Color.WHITE, 1.2)

func _update_time() -> void:
	if game.chasing:
		_time.text = ""  # сутки стоят
		return
	var left: float = game.timer.time_left
	if game.is_night():
		_time.text = Lang.t("До рассвета %s") % _clock_text(left)
		return
	left += (game.NIGHT - game.state) * game.morning_time
	var hurry: bool = left < HURRY_TIME and _edge_side(Signals.shop) != 0
	_time.text = Lang.t("До ночи %s — пора к лавке!" if hurry else "До ночи %s") % _clock_text(left)
	_time.modulate = Color(1.0, 0.65, 0.45) if hurry else Color.WHITE

func _clock_text(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]

# ─── Стрелки ─────────────────────────────────────────────────────────────────

# -1 — цель за левым краем экрана, 1 — за правым, 0 — видна
func _edge_side(target: Node2D) -> int:
	var x := target.get_global_transform_with_canvas().origin.x
	if x < 0.0:
		return -1
	return 1 if x > get_viewport_rect().size.x else 0

func _update_arrows(houses: Array) -> void:
	_arrows.clear()
	if game.chasing:
		queue_redraw()
		return
	_add_arrow(Signals.shop, "Лавка", ALARM if _alarm > 0.0 else GOLD)
	for house in houses.filter(func(h): return h.heart_found):
		_add_arrow(house, "Логово" if house.royal else "Дом монстров", PALE)
	if is_instance_valid(game.king) and game.king.alive:
		_add_arrow(game.king, "Король", ALARM)
	for mark in game.landmarks():
		_add_arrow(mark[0], mark[1], ALARM if mark[0] is Yaga else PALE)
	queue_redraw()

func _add_arrow(target: Node2D, title: String, color: Color) -> void:
	var side := _edge_side(target)
	if side == 0:
		return
	var away := absf(target.global_position.x - game.player.global_position.x)
	_arrows.append({"side": side, "color": color,
		"text": Lang.t("%s %d м") % [Lang.t(title), roundi(away / PIXELS_IN_METER)]})

func _draw() -> void:
	var font := get_theme_default_font()
	var rows := {-1: 0, 1: 0}
	for arrow in _arrows:
		var side: int = arrow.side
		var color: Color = arrow.color
		if color == ALARM and _alarm > 0.0 and fmod(_alarm, 0.4) < 0.2:
			color = Color.WHITE  # лавку бьют: стрелка мигает
		var y: float = ARROW_Y + rows[side] * ARROW_STEP
		rows[side] += 1
		var edge := 10.0 if side < 0 else size.x - 10.0
		var tip := edge - side * (3.0 + 3.0 * sin(_clock * 5.0))  # покачивается к цели
		var shape := PackedVector2Array([Vector2(tip, y), Vector2(tip - side * 20.0, y - 13.0), Vector2(tip - side * 20.0, y + 13.0)])
		draw_colored_polygon(shape, color)
		shape.append(shape[0])
		draw_polyline(shape, OUTLINE, 2.0, true)
		var width := font.get_string_size(arrow.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var at := Vector2(edge + 36.0 if side < 0 else edge - 36.0 - width, y + 7.0)
		draw_string_outline(font, at, arrow.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, OUTLINE)
		draw_string(font, at, arrow.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, color)
