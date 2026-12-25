class_name Dazed
extends Node2D
## Ступор у героя, у хромого Короля — пока он на колене (нужно поле dazed_left): над головой кружат кольца и искорки, из головы идут болотные пузырьки. Рисуется кодом.

var head := Vector2(0, -92)    # над шляпой, от середины героя
const GREEN := Color(0.66, 0.9, 0.42)
const GOLD := Color(1.0, 0.88, 0.4)

var _hero: Node2D
var _time: float = 0.0
var _show: float = 0.0
var _bubbles: Array = []       # [где, размер, возраст, качание]
var _next: float = 0.0

static func on(hero: Node2D, at := Vector2(0, -92)) -> void:
	var dazed := Dazed.new()
	dazed.head = at
	dazed._hero = hero
	dazed.z_index = 12          # поверх травы и камышей
	var light := CanvasItemMaterial.new()
	light.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	dazed.material = light
	hero.add_child(dazed)

func _process(delta: float) -> void:
	_time += delta
	var on: bool = _hero.dazed_left > 0.0
	_show = move_toward(_show, 1.0 if on else 0.0, delta * 6.0)
	_next -= delta
	if on and _next <= 0.0:
		_next = randf_range(0.07, 0.14)
		_bubbles.append([Vector2(randf_range(-14, 14), 26.0), randf_range(2.5, 6.5), 0.0, randf() * TAU])
	for bubble in _bubbles:
		bubble[2] += delta
	_bubbles = _bubbles.filter(func(b): return b[2] < 1.0)
	if not on and _show == 0.0 and _bubbles.is_empty():
		queue_free()
	queue_redraw()

func _draw() -> void:
	for ring in 2:              # два кольца вокруг макушки, качаются
		var points := PackedVector2Array()
		var tilt := sin(_time * 3.0 + ring * 2.0) * 0.22
		for i in 29:
			points.append(head + Vector2(0, ring * 9.0) + (Vector2.from_angle(i / 28.0 * TAU) * Vector2(27.0 - ring * 7.0, 6.5 - ring)).rotated(tilt))
		draw_polyline(points, Color(GREEN, 0.55 * _show), 2.0, true)
	for i in 4:                 # искорки бегут по кольцу
		var at := Vector2.from_angle(_time * 6.0 + i * TAU / 4.0) * Vector2(27.0, 6.5)
		_star(head + at.rotated(sin(_time * 3.0) * 0.22), 5.0 + sin(at.y) * 1.2, Color(GOLD, _show))
	for bubble in _bubbles:
		var k: float = bubble[2]
		var at: Vector2 = head + bubble[0] + Vector2(sin(_time * 5.0 + bubble[3]) * 5.0, -62.0 * k)
		var size: float = bubble[1] * (0.6 + 0.6 * k)
		draw_circle(at, size, Color(GREEN, 0.28 * (1.0 - k)))
		draw_arc(at, size, 0.0, TAU, 18, Color(GREEN, 0.9 * (1.0 - k)), 1.4, true)
		draw_circle(at + Vector2(-size, -size) * 0.35, size * 0.22, Color(1, 1, 1, 0.8 * (1.0 - k)))

func _star(at: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(i * TAU / 10.0 - PI / 2.0) * (size if i % 2 == 0 else size * 0.42))
	draw_colored_polygon(points, color)
