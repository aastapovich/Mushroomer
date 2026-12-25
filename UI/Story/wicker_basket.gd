class_name WickerBasket
extends Node2D
## Плетёная корзина крупно, её можно повернуть вокруг оси: плетение едет по кругу, ручка проходит перед тем, что внутри.
## Числа — из tools/story/basket_wink.py. Ноль узла — середина края корзины. Гриб кладут в inside.

const RX := 262.0              # край корзины: полширины и полглубины
const RY := 58.0
const LOW := 340.0             # докуда нарисован бок
const INK := Color(0.055, 0.043, 0.039)
const STRAW_D := Color(0.541, 0.353, 0.157)
const HANDLE := Vector2(248, 300)
const LOCKS := 48              # прядей в жгуте по всему краю и в ручке
const HANDLE_LOCKS := 34
# Листья: картинка, где лежит (от середины, лицом к нам), наклон, размер, снаружи ли на краю
const LEAVES := [["green", Vector2(-170, 10), -20.0, 1.25, false], ["dark", Vector2(-120, 26), 30.0, 1.25, false], ["green", Vector2(150, 18), -35.0, 1.25, false],
	["brown", Vector2(196, 2), 15.0, 1.25, false], ["dark", Vector2(100, 34), 10.0, 1.25, false], ["brown", Vector2(-60, 40), -12.0, 1.25, false],
	["green", Vector2(-150, 30), -24.0, 1.5, true], ["orange", Vector2(176, 22), 28.0, 1.3, true]]

var inside := Node2D.new()     # то, что лежит в корзине
var turn: float = 0.0:         # поворот, радианы: 0 — лицом к нам, PI — спиной
	set(value):
		if turn != value:
			turn = value
			_refresh()

var _back := Node2D.new()
var _near := Node2D.new()      # половина ручки, что перед грибом
var _side := Polygon2D.new()
var _front := Node2D.new()
var _leaves: Array[Sprite2D] = []
var _outline: PackedVector2Array

func _ready() -> void:
	_back.draw.connect(_draw_back)
	_near.draw.connect(_draw_near)
	_front.draw.connect(_draw_front)
	# бок собран из клеток: одним куском Godot такой контур не закрашивает
	var net := PackedVector2Array()
	var cells := []
	for row in 9:
		for i in 31:
			net.append(_edge(deg_to_rad(-90.0 + i * 6.0), LOW * row / 8.0))
			if row < 8 and i < 30:
				var at := row * 31 + i
				cells.append(PackedInt32Array([at, at + 1, at + 32, at + 31]))
	_side.polygon = net
	_side.polygons = cells
	for row in 9:
		_outline.append(net[row * 31 + 30])
	for i in range(29, -1, -1):
		_outline.append(net[8 * 31 + i])
	for row in range(7, -1, -1):
		_outline.append(net[row * 31])
	_side.color = _light(Vector2(0, 150))
	_side.material = ShaderMaterial.new()
	_side.material.shader = preload("res://UI/Story/wicker.gdshader")
	_side.material.set_shader_parameter("weave", load(BasketShot.ART + "weave.png"))
	for node in [_back, inside, _near, _side, _front]:
		add_child(node)
	for leaf in LEAVES:
		var sprite := Sprite2D.new()
		sprite.texture = load(BasketShot.ART + "leaf_%s.png" % leaf[0])
		sprite.scale = Vector2.ONE * leaf[3] / 4.0
		_leaves.append(sprite)
		_front.add_child(sprite)
	_refresh()

func _refresh() -> void:
	if not is_inside_tree():
		return
	for node in [_back, _near, _front]:
		node.queue_redraw()
	_side.material.set_shader_parameter("turn", turn)
	for i in _leaves.size():
		var leaf: Array = LEAVES[i]
		var first := asin(leaf[1].x / 255.0)
		var way := first + turn
		var sprite := _leaves[i]
		sprite.position = Vector2(255.0 * sin(way), leaf[1].y * cos(way) / cos(first))
		sprite.rotation = deg_to_rad(leaf[2]) * cos(way) / cos(first)
		sprite.modulate = _light(sprite.position)
		var home := _front if leaf[4] and cos(way) > 0.0 else _back   # что на дальнем краю — за грибом
		if sprite.get_parent() != home:
			sprite.reparent(home, false)

# Точка бока: угол вокруг оси и насколько ниже края
func _edge(way: float, low: float) -> Vector2:
	var k := clampf(low / LOW, 0.0, 1.0)
	return Vector2(lerpf(RX, 164.0, pow(k, 1.25)) * sin(way), low + RY * cos(way) * lerpf(1.0, 0.8, k))

# Луч падает сверху, к краям темнее
func _light(at: Vector2) -> Color:
	var far := (at + Vector2(-30, 132)).length() / 420.0
	var near := Color(1.0, 0.949, 0.863).lerp(Color(0.847, 0.706, 0.604), clampf(far / 0.45, 0.0, 1.0))
	return near.lerp(Color(0.353, 0.29, 0.4), clampf((far - 0.45) / 0.55, 0.0, 1.0))

func _draw_back() -> void:
	_draw_handle(_back, false)
	var hole := PackedVector2Array()
	for i in 60:
		hole.append(Vector2.from_angle(i * TAU / 60.0) * Vector2(RX, RY))
	_back.draw_colored_polygon(hole, Color(0.11, 0.065, 0.035))
	_back.draw_texture_rect(GasCloud.soft_circle(), Rect2(-170, -46, 340, 92), false, Color(0.75, 0.45, 0.18, 0.28))
	_draw_rim(_back, false)

func _draw_near() -> void:
	_draw_handle(_near, true)

func _draw_front() -> void:
	_front.draw_polyline(_outline, INK, 8.0, true)   # бока и низ, верх закроет край
	_draw_rim(_front, true)

# ─── Жгуты ───────────────────────────────────────────────────────────────────

# Край корзины: ближняя половина толще дальней
func _draw_rim(on: Node2D, near: bool) -> void:
	var width := 30.0 if near else 20.0
	var from := -90.0 if near else 90.0
	var arc := PackedVector2Array()
	for i in 46:
		arc.append(_edge(deg_to_rad(from + i * 4.0), 0.0))
	_cord(on, arc, width, arc)
	for i in LOCKS:
		var way := i * TAU / LOCKS + turn
		if (cos(way) > 0.0) == near:
			var half := 0.9 * TAU / LOCKS
			_lock(on, _edge(way - half, 0.0), _edge(way + half, 0.0), width)

# Ручка — дуга от края до края. Повернули корзину — одна её половина ближе к нам, другая дальше
func _handle_at(t: float) -> Vector3:
	var out := -cos(t) * HANDLE.x
	var deep := out * sin(-turn) / RX
	return Vector3(out * cos(turn), -6.0 - HANDLE.y * sin(t) + deep * RY, deep)

func _draw_handle(on: Node2D, near: bool) -> void:
	var flat := absf(sin(turn)) < 0.02
	for h in 2:
		var close := not flat and _handle_at(0.0 if h == 0 else PI).z > 0.0
		if close != near:
			continue
		var half := PackedVector2Array()   # от края корзины к верху; дальняя заходит чуть дальше, чтобы на верху не было шва
		for i in 21 if near else 24:
			var at := _handle_at((i if h == 0 else 40 - i) * PI / 40.0)
			half.append(Vector2(at.x, at.y))
		_cord(on, half, 34.0, half.slice(0, 19) if near else half)
	for i in HANDLE_LOCKS:
		var t := (i + 0.5) / HANDLE_LOCKS
		var close := not flat and _handle_at(0.0 if t < 0.5 else PI).z > 0.0
		if close == near:
			var a := _handle_at(PI * maxf(t - 0.9 / HANDLE_LOCKS, 0.0))
			var b := _handle_at(PI * minf(t + 0.9 / HANDLE_LOCKS, 1.0))
			_lock(on, Vector2(a.x, a.y), Vector2(b.x, b.y), 34.0)

func _cord(on: Node2D, points: PackedVector2Array, width: float, ink: PackedVector2Array) -> void:
	for layer in [[ink, width + 13.0, INK], [points, width, STRAW_D * _light(points[points.size() / 2])]]:
		on.draw_polyline(layer[0], Color(layer[2], 1.0), layer[1], true)
		if on == _front:
			for end in [points[0], points[points.size() - 1]]:
				on.draw_circle(end, layer[1] / 2.0, Color(layer[2], 1.0), true, -1.0, true)

# Одна прядь жгута: лежит наискось, острая с обоих концов
func _lock(on: Node2D, a: Vector2, b: Vector2, width: float) -> void:
	var across := (b - a).normalized().orthogonal() * -width * 0.36
	var mid := (a + b) / 2.0
	var color := Color(0.478, 0.298, 0.133).lerp(Color(0.941, 0.776, 0.502), clampf(mid.x / RX * 0.5 + 0.55, 0.0, 1.0)) * _light(mid)
	_blade(on, a + across, mid, b - across, width * 0.86, INK)
	_blade(on, a + across, mid, b - across, width * 0.62, Color(color, 1.0))

func _blade(on: Node2D, a: Vector2, m: Vector2, b: Vector2, width: float, color: Color) -> void:
	var one := PackedVector2Array()
	var two := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var at := a.lerp(m, t).lerp(m.lerp(b, t), t)
		var way := ((m - a) * (1.0 - t) + (b - m) * t).normalized().orthogonal()
		var half := width * 0.5 * pow(sin(PI * t), 0.8)
		one.append(at - way * half)
		two.append(at + way * half)
	two.reverse()
	one.append_array(two.slice(1, 8))
	if absf((b - a).cross(m - a)) + (b - a).length() < 2.0 or Geometry2D.triangulate_polygon(one).is_empty():
		return
	on.draw_colored_polygon(one, color)
	one.append(one[0])
	on.draw_polyline(one, color, 1.0, true)
