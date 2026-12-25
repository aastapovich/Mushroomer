class_name IzbaFly
extends Node2D
## Муха в избе. Сама летает по комнате и садится куда вздумается, а в сценке — куда скажут (go).
## Садится на узел (кружку, лицо) и едет вместе с ним.

const PERCHES := [Vector2(907, 399), Vector2(862, 398), Vector2(884, 391), Vector2(678, 469), Vector2(506, 140), Vector2(1066, 414), Vector2(330, 160), Vector2(1108, 428)]
const SIZE := 1.25
const INK := Color(0.055, 0.043, 0.039)
const PACE := 330.0

signal landed

var free: bool = true            # летает сама
var sits: bool = false
var _body: Texture2D
var _path := PackedVector2Array()
var _anchor: Node2D              # на ком сидит или куда летит. null — место в комнате
var _spot := Vector2(907, 399)
var _k: float = 0.0
var _speed: float = 1.0
var _wait: float = 1.0
var _time: float = 0.0
var _crawl: float = 0.0

func _ready() -> void:
	_body = load(Izba.ART + "fly.png")
	position = Vector2(960, 330)
	_wander()

## Полетела: на какой узел (или null), в какую его точку, за сколько секунд, через какие места комнаты
func go(anchor: Node2D, spot: Vector2, time: float, through: Array = []) -> void:
	free = false
	_fly(anchor, spot, time, through)

func release() -> void:
	if not free:
		free = true
		_wander()

func _wander() -> void:
	var spot: Vector2 = PERCHES.pick_random()
	while spot.distance_to(position) < 60.0:
		spot = PERCHES.pick_random()
	var side := Vector2(randf_range(-120, 120), randf_range(-130, -30))
	_fly(null, spot, maxf(position.distance_to(spot) / PACE, 0.6) + randf_range(0.3, 1.4), [position.lerp(spot, 0.35) + side, position.lerp(spot, 0.7) + side.rotated(1.6)])

func _fly(anchor: Node2D, spot: Vector2, time: float, through: Array) -> void:
	_path = PackedVector2Array([position])
	_path.append_array(through)
	_anchor = anchor
	_spot = spot
	_k = 0.0
	_speed = 1.0 / time
	sits = false

func _goal() -> Vector2:
	return get_parent().to_local(_anchor.to_global(_spot)) if is_instance_valid(_anchor) else _spot

func _process(delta: float) -> void:
	_time += delta
	if sits:
		_crawl += delta
		position = _goal() + Vector2(3.0 * sin(_crawl * 1.7) * smoothstep(0.4, 1.2, _crawl), 0)
		if free:
			_wait -= delta
			if _wait <= 0.0:
				_wander()
	else:
		_k += delta * _speed
		var points := _path.duplicate()
		points.append(_goal())
		var at := clampf(_k, 0.0, 1.0) * (points.size() - 1)
		var i := mini(int(at), points.size() - 2)
		var a := points[maxi(i - 1, 0)]
		var d := points[mini(i + 2, points.size() - 1)]
		var calm := minf(1.0, minf(_k, 1.0 - _k) * 5.0)   # у места не болтается
		position = points[i].cubic_interpolate(points[i + 1], a, d, at - i) + Vector2(sin(_time * 9.1) * 9.0 + sin(_time * 23.0) * 4.0, cos(_time * 11.3) * 8.0 + sin(_time * 19.0) * 3.0) * maxf(calm, 0.0)
		if _k >= 1.0:
			sits = true
			_crawl = 0.0
			_wait = randf_range(1.2, 4.0)
			landed.emit()
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * SIZE)
	if sits:
		for side in [-1.0, 1.0]:
			for i in 3:
				var rub := 0.9 * sin(_time * 22.0) if i == 0 else 0.0   # потирает лапки
				draw_line(Vector2(side * 2, 1), Vector2(side * (5 + i * 1.6), 4.6 - i * 1.4 + rub), INK, 1.3, true)
	var beat := 0.0 if sits else sin(_time * 190.0)
	for side in [-1.0, 1.0]:
		var wing := IzbaFace.curve([Vector2(side * 1.5, -3), Vector2(side * (5 if sits else 9), -8 - 3 * beat), Vector2(side * (9 if sits else 13), -5 - 5 * beat), Vector2(side * 6, -1)], true)
		draw_colored_polygon(wing, Color(0.91, 0.95, 1.0, 0.59))
		wing.append(wing[0])
		draw_polyline(wing, Color(0.35, 0.4, 0.45, 0.78), 1.0, true)
	draw_texture_rect(_body, Rect2(Vector2(-6, -9), _body.get_size() / 2.0), false)
