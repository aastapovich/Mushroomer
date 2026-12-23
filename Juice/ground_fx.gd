class_name GroundFx
extends Node2D
## Эффекты Короля на земле. Круги сплюснуты: мы смотрим на землю сбоку. Рисуются кодом.
## Позвать: Juice.ground(GroundFx.CRACK, место, размер, цвет, сколько секунд)

## WARNING — сюда сейчас ударит; CRACK — светящиеся трещины; WAVE — волна земли в обе стороны;
## RUNES — колдовской круг; PILLAR — столб света из могилы; BOLT — молния в точку target
enum {WARNING, CRACK, WAVE, RUNES, PILLAR, BOLT}

const FLAT := 0.08            # высота круга на земле от ширины: землю видно почти сбоку, круг лежит плашмя
const SOFT := [[9.0, 0.0225], [5.0, 0.04], [2.5, 0.065], [1.2, 0.08]]  # мягкая линия: слои [ширина, доля яркости]

var _kind: int
var _size: float
var _color: Color
var _life: float
var _target: Vector2
var _age: float = 0.0
var _lines: Array[PackedVector2Array] = []
var brightness: float = 1.0  # яркость меток: круг бомбы, прыжок и колдовской круг Короля. Меняется в админской панели

func _init() -> void:
	Tuning.apply(self, "fx")

static func add(stage: Node, kind: int, at: Vector2, size: float, color: Color, life: float, target: Vector2 = at) -> void:
	if stage == null:
		return
	var fx := GroundFx.new()
	fx._kind = kind
	fx._size = size
	fx._color = color
	fx._life = life
	fx._target = target - at
	fx.z_index = 12
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	fx.material = glow
	stage.add_child(fx)
	fx.global_position = at
	if kind == CRACK:
		fx._break_ground()

func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
	queue_redraw()

func _break_ground() -> void:
	for i in 11:
		var angle := TAU * i / 11.0 + randf_range(-0.2, 0.2)
		var line := PackedVector2Array([Vector2.ZERO])
		var length := _size * randf_range(0.55, 1.0)
		for step in range(1, 6):
			angle += randf_range(-0.45, 0.45)
			line.append(line[-1] + Vector2(cos(angle), sin(angle) * FLAT) * length / 5.0)
		_lines.append(line)

func _draw() -> void:
	var t := clampf(_age / _life, 0.0, 1.0)
	match _kind:
		WARNING: _draw_warning(t)
		CRACK: _draw_crack(t)
		WAVE: _draw_wave(t)
		RUNES: _draw_runes(t)
		PILLAR: _draw_pillar(t)
		BOLT: _draw_bolt(t)

# Граница видна сразу, а заливка дорастает до неё ровно к удару
func _draw_warning(t: float) -> void:
	var blink := 0.7 + 0.3 * sin(_age * lerpf(12.0, 40.0, t))
	_soft_fill(_size * maxf(t, 0.05), 0.17)
	_soft_line(_oval(_size), Color(_color, 0.4 + 0.4 * blink))

func _draw_crack(t: float) -> void:
	var grown := minf(_age / 0.12, 1.0)
	for line in _lines:
		var part := PackedVector2Array()
		for point in line:
			part.append(point * grown)
		draw_polyline(part, Color(_color, 0.35 * (1.0 - t)), 9.0 * (1.0 - t) + 1.0)
		draw_polyline(part, Color(_color.lightened(0.6), 1.0 - t), 3.0 * (1.0 - t) + 0.5)

func _draw_wave(t: float) -> void:
	var reach := _size * (1.0 - pow(1.0 - t, 2.0))
	var fade := 1.0 - t
	draw_polyline(_oval(maxf(reach, 2.0)), Color(_color, fade), 10.0 * fade + 1.0, true)
	for side: float in [-1.0, 1.0]:  # гребни земли бегут к краям
		for i in 5:
			var x := side * (reach - i * 13.0)
			var height := (46.0 - i * 8.0) * fade * (0.8 + 0.2 * sin(_age * 60.0 + i))
			if x * side > 0.0 and height > 1.0:
				draw_colored_polygon(PackedVector2Array([Vector2(x - 8.0, 2.0), Vector2(x + side * 7.0, -height), Vector2(x + 8.0, 2.0)]), Color(_color, 0.5 * fade))

func _draw_runes(t: float) -> void:
	var alpha := minf(t / 0.12, 1.0) * minf((1.0 - t) / 0.3, 1.0)
	var r := _size * minf(0.3 + t / 0.15, 1.0)
	_soft_fill(r, 0.08 * alpha)
	_soft_line(_oval(r), Color(_color, alpha), 1.2)
	_soft_line(_oval(r * 0.78), Color(_color, 0.7 * alpha), 0.7)
	for turn in 2:  # два треугольника крутятся навстречу друг другу
		var star := PackedVector2Array()
		for i in 4:
			star.append(_flat(r * 0.78, TAU * i / 3.0 + _age * (1.6 if turn == 0 else -1.6)))
		_soft_line(star, Color(_color.lightened(0.3), alpha), 0.9)
	for i in 10:  # руны поднимаются от края
		var foot := _flat(r * 0.89, TAU * i / 10.0 + _age * 0.7)
		var rise := fmod(_age * 60.0 + i * 17.0, 50.0)
		var rune := Color(_color.lightened(0.5), minf(0.6 * alpha * brightness * (1.0 - rise / 50.0), 1.0))
		draw_line(foot + Vector2(0, -rise), foot + Vector2(0, -rise - 9.0), Color(rune, rune.a * 0.3), 6.0)
		draw_line(foot + Vector2(0, -rise), foot + Vector2(0, -rise - 9.0), rune, 2.0)

func _draw_pillar(t: float) -> void:
	var width := _size * 0.16 * sin(minf(t * 1.6, 1.0) * PI * 0.5) * (1.0 - t * t)
	for layer in [1.0, 0.45]:
		var foot := Color(_color.lightened(1.0 - layer), 0.6 * (1.0 - t))
		var top := Color(foot, 0.0)
		var w: float = maxf(width * layer, 0.5)
		draw_polygon(PackedVector2Array([Vector2(-w, 2), Vector2(w, 2), Vector2(w * 0.7, -_size), Vector2(-w * 0.7, -_size)]), PackedColorArray([foot, foot, top, top]))

# Ломаная каждый кадр новая: молния дрожит
func _draw_bolt(t: float) -> void:
	var across := _target.normalized().orthogonal()
	var line := PackedVector2Array([Vector2.ZERO])
	for i in range(1, 9):
		line.append(_target * i / 9.0 + across * randf_range(-_size, _size))
	line.append(_target)
	draw_polyline(line, Color(_color, 0.45 * (1.0 - t)), 9.0)
	draw_polyline(line, Color(_color.lightened(0.7), 1.0 - t), 2.5)

# Широкий бледный слой, к середине ярче: край расплывается, как в дымке
func _soft_line(points: PackedVector2Array, color: Color, width: float = 1.0) -> void:
	for layer: Array in SOFT:
		draw_polyline(points, Color(color, minf(color.a * layer[1] * brightness, 1.0)), layer[0] * width, true)

# Пять овалов один в другом: заливка гуще к середине, край растворяется
func _soft_fill(r: float, alpha: float) -> void:
	for k in 5:
		draw_colored_polygon(_oval(r * (1.0 - k * 0.07)), Color(_color, minf(alpha * brightness / 5.0, 1.0)))

func _flat(r: float, angle: float) -> Vector2:
	return Vector2(cos(angle) * r, sin(angle) * r * FLAT)

func _oval(r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 41:
		points.append(_flat(r, TAU * i / 40.0))
	return points
