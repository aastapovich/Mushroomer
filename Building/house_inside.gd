class_name HouseInside
extends Node2D
## Нутро дома монстров: свет и темнота за его стёклами и проёмом двери, а перед ними — тень скелета.
## Стоит позади картинки дома, поэтому стены сами закрывают тень, пока она идёт от окна к двери.
## Не Sprite2D нарочно: HouseFall разбрасывает спрайты дома кусками.

const ROOM := preload("res://Assets/World/Decor/Hous/house_inside.png")
const SHADOW := preload("res://Assets/World/Decor/Hous/house_shadow.png")
const FROM := -108.0          # откуда и докуда идёт тень (единицы игры, от середины дома)
const TO := 34.0
const PACE := 75.0            # с какой скоростью
const STEP := 30.0            # длина двух шагов: так часто она покачивается

const PICTURE_SCALE := 0.4   # HOUSE_SCALE в monster_hous.gd

var busy: bool = false
var _x: float

func _ready() -> void:
	show_behind_parent = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## Скелет проходит за окном к двери; потом зовёт at_door
func stroll(at_door: Callable) -> void:
	busy = true
	var tween := create_tween()
	tween.tween_method(_walk, FROM, TO, (TO - FROM) / PACE)
	tween.tween_callback(func():
		busy = false
		queue_redraw()
		at_door.call())

func _walk(x: float) -> void:
	_x = x
	queue_redraw()

func _draw() -> void:
	draw_texture(ROOM, -ROOM.get_size() / 2.0)
	if busy:
		var bob := Vector2(_x, -absf(sin(_x / STEP * TAU)) * 2.0) / PICTURE_SCALE
		draw_texture(SHADOW, bob - SHADOW.get_size() / 2.0)
