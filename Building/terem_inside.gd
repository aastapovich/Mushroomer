class_name TeremInside
extends HouseInside
## Нутро терема: внизу к двери идёт тень скелета, а наверху из окна в окно ковыляет сам Король.

const LORD := preload("res://Assets/World/Decor/KingHouse/king_shadow.png")
const EDGE := 94.0             # докуда он доходит: дальше — стены
const SILL := -190.0           # по этой высоте идёт
const WALK := 26.0             # единиц эскиза в секунду
const LIMP := 1.15             # секунд на шаг с костылём

var _lord_x: float = -EDGE
var _lord_way: float = 1.0
var _lord_rest: float = 2.0
var _time: float = 0.0

func _init() -> void:
	room = preload("res://Assets/World/Decor/KingHouse/inside.png")
	picture_scale = TeremLook.SIZE / TeremLook.PX
	from = -92.0
	to = 78.0
	floor_shift = 91.0         # тень нарисована под пол обычного дома

func _process(delta: float) -> void:
	_time += delta
	if _lord_rest > 0.0:
		_lord_rest -= delta
		return
	# шагнул здоровой ногой, подтянул больную
	_lord_x += _lord_way * WALK * delta * (0.35 + 1.3 * maxf(0.0, sin(_time / LIMP * TAU)))
	if absf(_lord_x) > EDGE:
		_lord_x = EDGE * _lord_way
		_lord_way = -_lord_way
		_lord_rest = randf_range(2.0, 6.0)
	queue_redraw()

func _draw() -> void:
	super._draw()
	var beat := sin(_time / LIMP * TAU)
	var foot := TeremLook.HINGE + (Vector2(_lord_x, SILL + maxf(0.0, -beat) * 3.0) - TeremLook.HINGE).rotated(TeremLook.TILT)
	draw_set_transform((foot - TeremLook.HOUSE_MID) * TeremLook.PX, TeremLook.TILT + 0.07 * beat, Vector2(_lord_way, 1.0))
	draw_texture(LORD, Vector2(-LORD.get_width() / 2.0, -LORD.get_height()))
	draw_set_transform(Vector2.ZERO)
