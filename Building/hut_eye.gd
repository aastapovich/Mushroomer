class_name HutEye
extends Node2D
## Глаз избушки в чердачном окошке. Косится на грибы, щурится от удовольствия, обиженно закрывается.
## Висит на рисунке лавки (Visual). Картинка — tools/morning/morning_generator.py

enum Mood { GONE, OPEN, HAPPY, SHUT }

const ART := preload("res://Assets/World/Morning/eyes.png")
const CELL := 64.0
const PX := 3.0                # картинка втрое крупнее
const SIZE := 0.8
const ROOF := [0, 0, 1, 1, 2, 3]                       # строка листа для каждого уровня лавки
const AT := [-266.0, -266.0, -286.0, -299.5, -312.5, -320.0]  # окошко на рисунке лавки
const LOOK := Vector2(9.0, 5.0)                        # как далеко ходит зрачок
const BLINK := 4.1

var mood: Mood = Mood.GONE:
	set(value):
		if value == mood:
			return
		mood = value
		if _fade:
			_fade.kill()
		_fade = create_tween()
		_fade.tween_property(self, "modulate:a", 0.0 if mood == Mood.GONE else 1.0, 0.5)
var target := Vector2.ZERO     # куда смотрит, в глобальных координатах
var _look := Vector2.ZERO
var _time: float = 0.0
var _fade: Tween

func _ready() -> void:
	scale = Vector2.ONE * SIZE
	modulate.a = 0.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

func _process(delta: float) -> void:
	_time += delta
	visible = modulate.a > 0.01
	if not visible:
		return
	position = Vector2(-1.0, AT[_level()])
	var way := (target - to_global(Vector2(0.0, -22.0))).normalized()
	_look = _look.lerp(way * LOOK, minf(delta * 9.0, 1.0))
	queue_redraw()

func _level() -> int:
	return clampi(get_parent().level, 0, AT.size() - 1)

func _draw() -> void:
	var row: int = ROOF[_level()]
	if mood == Mood.HAPPY:
		_cell(2, row)
	elif mood == Mood.SHUT or fmod(_time, BLINK) < 0.12:
		_cell(3, row)
	else:
		_cell(0, row)
		_cell(4, 0, Vector2(0.0, -20.0) + _look)
		_cell(1, row)
	if mood != Mood.SHUT:
		Wood.glow(self, Vector2(0.0, -22.0), Vector2(120, 120), Color(1.0, 0.75, 0.3, 0.26 + 0.05 * sin(_time * 3.0)))

func _cell(col: int, row: int, at := Vector2.ZERO) -> void:
	var from := Rect2(Vector2(col, row) * CELL * PX, Vector2.ONE * CELL * PX)
	draw_texture_rect_region(ART, Rect2(at - Vector2(CELL / 2.0, CELL - 8.0), Vector2.ONE * CELL), from)
