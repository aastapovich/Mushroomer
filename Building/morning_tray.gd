class_name MorningTray
extends Node2D
## Поднос с тремя грибами на прилавке. Висит на рисунке лавки (Visual), поверх стен.
## Кто его выносит и убирает — morning_treat.gd. Картинки — tools/morning/morning_generator.py

const ORDER := ["red", "blue", "gold"]
const ART := {
	"red": preload("res://Assets/World/Morning/red.png"),
	"blue": preload("res://Assets/World/Morning/blue.png"),
	"gold": preload("res://Assets/World/Morning/gold.png"),
	"tray": preload("res://Assets/World/Morning/tray.png"),
}
const GLOW := {"red": Color(1.0, 0.5, 0.35), "blue": Color(0.6, 0.95, 1.0), "gold": Color(1.0, 0.85, 0.4)}
const PX := 3.0
const AT := Vector2(0, -50)
const SIZE := 0.8
const STEP := 68.0             # между грибами
const FOOT := -9.0             # ножки грибов на доске
const KEY_AT := Vector2(0, 40)  # клавиша — на стенке под подносом
const KEY_SIZE := Vector2(46, 48)
const DIM := Color(0.85, 0.85, 0.85)

var out: bool = false:         ## вынесли
	set(value):
		if value == out:
			return
		out = value
		if out:
			_gone = -1
		if _tween:
			_tween.kill()
		_tween = create_tween().set_parallel(true)
		_tween.tween_property(self, "_up", 1.0 if out else 0.0, 0.5).set_trans(Tween.TRANS_BACK if out else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
var chosen: int = -1           ## на каком остановились; -1 — ни на каком
var calls: bool = false        ## герой рядом: показать клавишу
var _key: float = 0.0
var _lift: Array[float] = [0.0, 0.0, 0.0]
var _up: float = 0.0
var _time: float = 0.0
var _tween: Tween
var _flying: int = -1          # летит в рот
var _gone: int = -1            # этого на подносе уже нет
var _fly_at := Vector2.ZERO
var _fly_size: float = 1.0

func _ready() -> void:
	scale = Vector2.ONE * SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

func _process(delta: float) -> void:
	_time += delta
	visible = _up > 0.01 or _flying >= 0
	position = AT + Vector2(0.0, (_up - 1.0) * 14.0)
	self_modulate.a = clampf(_up * 1.5, 0.0, 1.0)
	get_parent().leaning = clampf(_up, 0.0, 1.0)
	_key = move_toward(_key, 1.0 if calls and chosen < 0 else 0.0, delta * 5.0)
	for i in 3:
		_lift[i] = move_toward(_lift[i], 1.0 if i == chosen else 0.0, delta * 7.0)
	if visible:
		queue_redraw()

func _draw() -> void:
	_put("tray", Vector2.ZERO, 1.0)
	for i in 3:
		if i == _gone:
			continue
		var kind: String = ORDER[i]
		var at := Vector2((i - 1) * STEP, FOOT)
		var light := _lift[i] if chosen >= 0 else 0.4 + 0.2 * sin(_time * 2.0 + i * 2.1)
		Wood.glow(self, at - Vector2(0, 24), Vector2(150, 130), Color(GLOW[kind], 0.4 * light))
		_put(kind, at - Vector2(0, 7.0 * _lift[i]), 0.7 + 0.1 * _lift[i], DIM.lerp(Color.WHITE, _lift[i]) if chosen >= 0 else Color.WHITE)
	if _key > 0.0:
		_draw_key(KEY_AT + Vector2(0.0, 3.0 * sin(_time * 4.0)))
	if _flying >= 0:
		Wood.glow(self, _fly_at - Vector2(0, 24), Vector2(150, 130), Color(GLOW[ORDER[_flying]], 0.4))
		_put(ORDER[_flying], _fly_at, 0.8 * _fly_size)

# Клавиша G: светлая кнопка с тёмным нижним краем
func _draw_key(at: Vector2) -> void:
	var cap := StyleBoxFlat.new()
	cap.bg_color = Color(Wood.CREAM, _key)
	cap.border_color = Color(Wood.DARK, _key)
	cap.set_border_width_all(3)
	cap.border_width_bottom = 8
	cap.set_corner_radius_all(9)
	cap.draw(get_canvas_item(), Rect2(at - KEY_SIZE / 2.0, KEY_SIZE))
	draw_string(Wood.TITLE_FONT, at + Vector2(-KEY_SIZE.x / 2.0, 9.0), "G", HORIZONTAL_ALIGNMENT_CENTER, KEY_SIZE.x, 32, Color(Wood.DARK, _key))

func _put(kind: String, at: Vector2, k: float, tint := Color.WHITE) -> void:
	var box: Vector2 = ART[kind].get_size() / PX * k
	draw_texture_rect(ART[kind], Rect2(at - Vector2(box.x / 2.0, box.y - 8.0 * k), box), false, tint)

## Середина гриба, в глобальных координатах
func spot(i: int) -> Vector2:
	return to_global(Vector2((i - 1) * STEP, FOOT - 26.0))

## Гриб перелетает с подноса в рот — герою или избушке
func fly(i: int, to: Vector2) -> void:
	var from := Vector2((i - 1) * STEP, FOOT)
	var goal := to_local(to) + Vector2(0.0, 14.0)
	_flying = i
	_gone = i
	_fly_size = 1.0
	var tween := create_tween()
	tween.tween_method(func(k: float):
		_fly_at = from.lerp(goal, k) - Vector2(0.0, sin(k * PI) * 70.0)
		_fly_size = 1.0 - 0.55 * k * k, 0.0, 1.0, 0.55)
	await tween.finished
	_flying = -1
