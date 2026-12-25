class_name HouseInside
extends Node2D
## Нутро дома монстров: свет и темнота за его стёклами и проёмом двери, а перед ними — тень скелета.
## Стоит позади картинки дома, поэтому стены сами закрывают тень, пока она идёт от окна к двери.
## Не Sprite2D нарочно: HouseFall разбрасывает спрайты дома кусками.

var room: Texture2D = preload("res://Assets/World/Decor/Hous/house_inside.png")
const SHADOW := preload("res://Assets/World/Decor/Hous/house_shadow.png")
var from := -108.0          # откуда и докуда идёт тень (единицы игры, от середины дома)
var to := 34.0
const PACE := 75.0            # с какой скоростью
const STEP := 30.0            # длина двух шагов: так часто она покачивается

var picture_scale := 0.4     # HOUSE_SCALE в monster_hous.gd

var floor_shift := 0.0       # на сколько ниже, чем в обычном доме, пол

var busy: bool = false
var _x: float

func _ready() -> void:
	show_behind_parent = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## Скелет проходит за окном к двери; потом зовёт at_door
func stroll(at_door: Callable) -> void:
	busy = true
	var tween := create_tween()
	tween.tween_method(_walk, from, to, (to - from) / PACE)
	tween.tween_callback(func():
		busy = false
		queue_redraw()
		at_door.call())

func _walk(x: float) -> void:
	_x = x
	queue_redraw()

func _draw() -> void:
	draw_texture(room, -room.get_size() / 2.0)
	if busy:
		var bob := Vector2(_x, -absf(sin(_x / STEP * TAU)) * 2.0 + floor_shift) / picture_scale
		draw_texture(SHADOW, bob - SHADOW.get_size() / 2.0)
