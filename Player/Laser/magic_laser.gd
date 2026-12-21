class_name MagicLaser
extends Node2D
## Магический лазер: на конце палки растёт лунный шар, герой бьёт им в землю, и оттуда в обе стороны рвётся луч.
## Кого он достаёт, решает player.gd; здесь — вид и мгновение, когда луч долетел до каждого врага.

enum {CHARGE, FALL, BEAM, FIZZLE}

const FALL_TIME := 0.17        # шар летит с палки до земли
const REACH := 62.0            # на сколько впереди героя он падает
const HEIGHT := 36.0           # на какой высоте над землёй идёт луч
const SPEED := 3000.0          # как быстро он летит (точек в секунду)
const HOLD := 0.38             # сколько светит в полную силу, когда долетел
const FADE := 0.5
const ORB := 11.5              # размер готового шара
const DIM := 0.42              # насколько темнеет лес, пока шар растёт
const STEP := 7.0              # через сколько точек луч изгибается
# Слои луча от заднего к переднему: полутолщина и цвет, к краям тают
const LAYERS := [[30.0, Color(0.1, 0.4, 1.0, 0.13)], [8.0, Color(0.2, 0.7, 1.0, 0.4)],
	[3.6, Color(0.6, 0.95, 1.0, 0.85)], [1.8, Color(1.0, 1.0, 1.0, 1.0)]]
const COIL := 11.0             # размах спирали вокруг луча
const RING_GAP := 120.0        # через сколько точек луч оставляет кольцо
const SPARKS := 16             # искр, которые шар втягивает

var _hero: Node2D
var _casting: Callable         # колдует ли герой ещё: его могли сбить
var _strike: Callable          # что сделать с врагом, до которого долетел луч
var _targets: Array = []
var _stage: int = CHARGE
var _age: float = 0.0          # сколько идёт этот шаг
var _time: float = 0.0
var _size: float = 0.0
var _orb: Vector2
var _from: Vector2             # откуда шар сорвался
var _to: Vector2               # куда упал: отсюда идёт луч
var _left: float
var _right: float
var _trail: Array[Vector2] = []
var _rings: Array = []         # [место, сколько уже живёт]
var _next_ring: float = RING_GAP
var _sparks: Array = []        # [угол, когда родится, откуда летит]
var _light := PointLight2D.new()
var _dark := Node2D.new()

## Шар появляется на конце палки. casting() — герой всё ещё колдует
static func charge(hero: Node2D, casting: Callable) -> MagicLaser:
	var laser := MagicLaser.new()
	laser._hero = hero
	laser._casting = casting
	hero.get_parent().add_child(laser)
	return laser

func _ready() -> void:
	top_level = true           # рисуем прямо в местах карты
	global_position = Vector2.ZERO
	z_index = 13
	material = _glow(CanvasItemMaterial.BLEND_MODE_ADD)
	_dark.material = _glow(CanvasItemMaterial.BLEND_MODE_MIX)
	_dark.z_index = -1
	_dark.draw.connect(_draw_dark)
	add_child(_dark)
	_light.texture = GasCloud.soft_circle()
	_light.color = Juice.MOON
	_light.energy = 0.0
	add_child(_light)
	for i in SPARKS:
		_sparks.append([randf() * TAU, randf(), randf_range(70.0, 130.0)])
	_orb = _hero.stick_tip()

# Ночь не гасит
func _glow(blend: int) -> CanvasItemMaterial:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = blend
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return glow

## Герой ударил палкой: шар летит в землю, луч пройдёт от left до right и коснётся каждого из targets
func release(dir: float, left: float, right: float, targets: Array, strike: Callable) -> void:
	_from = _orb
	_to = Vector2(_hero.global_position.x + dir * REACH, Gib.GROUND - HEIGHT)
	_left = minf(left, _to.x - RING_GAP)
	_right = maxf(right, _to.x + RING_GAP)
	_targets = targets
	_strike = strike
	_go(FALL)

## Не вышло: шар гаснет
func fizzle() -> void:
	if _stage == CHARGE:
		_go(FIZZLE)

func _go(stage: int) -> void:
	_stage = stage
	_age = 0.0

func _process(delta: float) -> void:
	_age += delta
	_time += delta
	match _stage:
		CHARGE:
			if not is_instance_valid(_hero) or not _casting.call():
				fizzle()
			else:
				_orb = _hero.stick_tip()
				_size = ORB * smoothstep(0.1, 0.6, _age)
		FALL:
			var t := minf(_age / FALL_TIME, 1.0)
			t *= t                 # разгоняется
			var over := Vector2(_to.x, _from.y)  # не сквозь героя, а дугой перед ним
			_orb = _from.lerp(over, t).lerp(over.lerp(_to, t), t)
			_trail.append(_orb)
			if _age >= FALL_TIME:
				_burst()
		BEAM:
			_fly(delta)
			if _age >= _arrive() + HOLD + FADE:
				queue_free()
		FIZZLE:
			_size = maxf(_size - delta * 70.0, 0.0)
			if _size == 0.0:
				queue_free()
	_shine()
	queue_redraw()
	_dark.queue_redraw()

# Шар разбился о землю
func _burst() -> void:
	_go(BEAM)
	_trail.clear()
	var ground := Vector2(_to.x, Gib.GROUND - 3.0)
	Sounds.play("Лазер", _to, 0.0)
	Juice.explosion(_to, 0.6, Juice.MOON)
	Juice.screen_flash(Juice.MOON, 0.14)
	Juice.shake(1.0)
	Juice.slow(0.3, 0.45)
	Juice.ground(GroundFx.PILLAR, ground, 300.0, Juice.MOON, 0.8)
	Juice.ground(GroundFx.CRACK, ground, 140.0, Juice.MOON, 1.5)
	Juice.ground(GroundFx.WAVE, ground, 240.0, Juice.MOON, 0.6)
	Juice.ground(GroundFx.RUNES, ground, 95.0, Juice.MOON, 1.2)

func _arrive() -> float:
	return maxf(_right - _to.x, _to.x - _left) / SPEED

# Сколько сейчас силы: 1 — светит, к 0 — истончается
func _power() -> float:
	return 1.0 - smoothstep(0.0, 1.0, (_age - _arrive() - HOLD) / FADE)

func _fly(delta: float) -> void:
	var front := _age * SPEED
	for ring in _rings:
		ring[1] += delta
	_rings = _rings.filter(func(ring): return ring[1] < 0.45)
	while _next_ring < front:
		for x: float in [_to.x - _next_ring, _to.x + _next_ring]:
			if x > _left and x < _right:
				_rings.append([x, 0.0])
				if randf() < 0.5:  # с луча на землю срываются молнии
					Juice.ground(GroundFx.BOLT, Vector2(x, _to.y), 9.0, Juice.MOON, 0.25, Vector2(x + randf_range(-50.0, 50.0), Gib.GROUND))
		_next_ring += RING_GAP
	var landed := _age >= _arrive()
	for enemy in _targets.duplicate():
		if not is_instance_valid(enemy) or not enemy.alive:
			_targets.erase(enemy)
		elif landed or absf(enemy.global_position.x - _to.x) <= front:
			_targets.erase(enemy)
			_strike.call(enemy)

func _shine() -> void:
	if _stage == BEAM:
		_light.position = Vector2((_left + _right) / 2.0, _to.y)
		_light.scale = Vector2((_right - _left) / 40.0, 9.0)
		_light.energy = 0.55 * _power() * minf(_age * SPEED / 300.0, 1.0)
	else:
		_light.position = _orb
		_light.scale = Vector2.ONE * 9.0
		_light.energy = 1.4 * _size / ORB

# ─── Рисунок ─────────────────────────────────────────────────────────────────

func _draw_dark() -> void:
	var alpha := DIM * _size / ORB
	if _stage == BEAM:
		alpha = DIM * 0.7 * _power()
	_dark.draw_rect(Rect2(_orb - Vector2(4000.0, 2500.0), Vector2(8000.0, 5000.0)), Color(0.0, 0.01, 0.06, alpha))

func _draw() -> void:
	if _stage == BEAM:
		_draw_beam()
		return
	for i in _trail.size():
		var k := (i + 1.0) / _trail.size()
		_soft(_trail[i], ORB * 2.2 * k, Color(Juice.MOON, 0.35 * k))
	if _stage == CHARGE:
		_draw_gathering()
	_draw_orb(_orb, _size * (1.0 + 0.06 * sin(_time * 45.0)))

func _soft(at: Vector2, r: float, color: Color) -> void:
	draw_texture_rect(GasCloud.soft_circle(), Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, color)

# Шар: сияние, тело, блик сбоку и три кольца, которые крутятся вокруг него
func _draw_orb(at: Vector2, r: float) -> void:
	if r < 0.5:
		return
	_soft(at, r * 5.0, Color(0.15, 0.5, 1.0, 0.55))
	_soft(at, r * 2.4, Color(0.3, 0.85, 1.0, 0.9))
	draw_circle(at, r, Color(0.25, 0.65, 0.95, 0.8), true, -1.0, true)
	_soft(at + Vector2(-0.25, -0.3) * r, r * 0.95, Color.WHITE)
	for i in 3:
		var tilt := i * PI / 3.0 + _time * 1.5
		var flat := 0.35 + 0.2 * sin(_time * 5.0 + i * 2.0)
		var last := Vector2.INF
		for k in 25:
			var turn := TAU * k / 24.0
			var point := at + Vector2(cos(turn) * r * 1.75, sin(turn) * r * 1.75 * flat).rotated(tilt)
			if last != Vector2.INF:  # ближний край кольца ярче дальнего
				var near := 0.5 + 0.5 * sin(turn + _time * 9.0)
				draw_line(last, point, Color(0.75, 1.0, 1.0, lerpf(0.12, 0.95, near)), lerpf(0.8, 2.2, near))
			last = point

# Лунный свет стекает на палку, искры слетаются в шар
func _draw_gathering() -> void:
	var k := _size / ORB
	var top := _orb + Vector2(-60.0, -620.0)
	for width: float in [30.0, 11.0]:
		var foot := Color(0.55, 0.9, 1.0, 0.3 * k)
		var none := Color(foot, 0.0)
		draw_polygon(PackedVector2Array([_orb + Vector2(-width * 0.25, 0.0), _orb + Vector2(width * 0.25, 0.0), top + Vector2(width, 0.0), top - Vector2(width, 0.0)]),
			PackedColorArray([foot, foot, none, none]))
	for spark in _sparks:
		var way := fmod(_time * 1.9 + spark[1], 1.0)
		var angle: float = spark[0] + way * 2.2
		var far: float = spark[2] * (1.0 - way * way)
		var at := _orb + Vector2.from_angle(angle) * far
		draw_line(at, _orb + Vector2.from_angle(angle - 0.16) * (far + 14.0), Color(0.7, 1.0, 1.0, sin(way * PI) * 0.9), 1.0 + way * 1.6)

func _draw_beam() -> void:
	var power := _power()
	var front := _age * SPEED
	var from := maxf(_left, _to.x - front)
	var to := minf(_right, _to.x + front)
	var count := maxi(ceili((to - from) / STEP), 2)
	var line := PackedVector2Array()
	var wide := PackedFloat32Array()
	var punch := 1.0 + 0.7 * maxf(1.0 - _age / 0.25, 0.0)  # в первый миг луч толще
	for i in count + 1:
		var x := lerpf(from, to, float(i) / count)
		var tip := sqrt(clampf(minf(x - from, to - x) / 110.0, 0.0, 1.0))  # концы острые
		line.append(Vector2(x, _to.y + 2.5 * sin(x * 0.03 - _time * 30.0) * power))
		wide.append(tip * power * punch * (1.0 + 0.14 * sin(x * 0.045 - _time * 55.0) + 0.09 * sin(x * 0.11 + _time * 38.0)))
	for x: float in [from, to]:
		_soft(Vector2(x, _to.y), 18.0 * power, Color(0.6, 0.95, 1.0, 0.7 * power))
	_band(line, wide, 60.0, Color(0.1, 0.4, 1.0, 0.12 * power), Gib.GROUND - _to.y, 0.16)  # отсвет на земле
	_draw_coil(line, wide, power, false)
	for layer in LAYERS:
		_band(line, wide, layer[0], Color(layer[1], layer[1].a * minf(power * 1.5, 1.0)))
	_draw_coil(line, wide, power, true)
	for ring in _rings:
		var t: float = ring[1] / 0.45
		var r := lerpf(6.0, 30.0, sqrt(t))
		draw_polyline(_hoop(Vector2(ring[0], _to.y), r), Color(0.7, 0.97, 1.0, (1.0 - t) * 0.5), 1.4 * (1.0 - t) + 0.4, true)
	_soft(_to, 50.0 * power * punch, Color(0.3, 0.75, 1.0, 0.45 * power))
	_soft(_to, 14.0 * power * punch, Color(1.0, 1.0, 1.0, power))

# Кольцо вокруг луча: мы видим его почти с ребра
func _hoop(at: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 21:
		points.append(at + Vector2(cos(TAU * i / 20.0) * r * 0.26, sin(TAU * i / 20.0) * r))
	return points

# Две нити обвивают луч. front — та их часть, что ближе к нам: она поверх луча и ярче
func _draw_coil(line: PackedVector2Array, wide: PackedFloat32Array, power: float, front: bool) -> void:
	var swing := COIL * (1.0 + (1.0 - power) * 1.2)  # гаснет — нити расходятся
	for strand in 2:
		for i in line.size() - 1:
			var a := line[i].x * 0.04 - _time * 26.0 * signf(line[i].x - _to.x) + strand * PI
			var near := cos(a)
			if (near > 0.0) != front:
				continue
			var b := line[i + 1].x * 0.04 - _time * 26.0 * signf(line[i].x - _to.x) + strand * PI
			var tip := minf(wide[i] / maxf(power, 0.01), 1.0)
			draw_line(line[i] + Vector2(0.0, sin(a) * swing * tip), line[i + 1] + Vector2(0.0, sin(b) * swing * tip),
				Color(0.75, 1.0, 1.0, (0.15 + 0.5 * absf(near)) * power), (0.7 + 0.7 * absf(near)) if front else 0.7, true)

# Полоса с мягкими краями вдоль линии. drop — насколько опустить, flat — насколько сплющить
func _band(line: PackedVector2Array, wide: PackedFloat32Array, half: float, color: Color, drop: float = 0.0, flat: float = 1.0) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var corners := PackedInt32Array()
	var none := Color(color, 0.0)
	for i in line.size():
		var middle := line[i] + Vector2(0.0, drop)
		var side := Vector2(0.0, half * wide[i] * flat)
		points.append_array([middle - side, middle, middle + side])
		colors.append_array([none, color, none])
		if i > 0:
			var n := i * 3
			corners.append_array([n - 3, n - 2, n, n - 2, n + 1, n, n - 2, n - 1, n + 1, n - 1, n + 2, n + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners, points, colors)
