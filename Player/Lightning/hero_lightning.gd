class_name HeroLightning
extends Node2D
## Молния героя (W): из конца палки дугой в землю. Слои Line2D: мягкое голубое свечение и тонкая белая сердцевина.
## Вспыхивает трижды почти на одном месте (дрожит), потом медленно остывает: белое уходит в синеву.
## Кого она бьёт, решает player.gd; здесь только вид и звук.

const DEPTH := 4               # сколько раз делим каждый кусок дуги: мелкие изломы
const ROUGH := 0.24            # размах изломов от длины отрезка
const SHIVER := 2.5            # на сколько точек сдвигаются изломы при повторной вспышке
const FLASHES := [[0.0, 0.05], [0.075, 0.04], [0.14, 0.05]]  # вспышки: начало и длина, секунды
const FADE := 0.45            # после последней вспышки медленно остывает: белое уходит в синеву
const COOL := Color(0.35, 0.55, 1.0)  # цвет остывшей молнии
# Слои от заднего к переднему: ширина, цвет, мягкий ли край
const LAYERS := [[64.0, Color(0.15, 0.4, 1.0, 0.3), true], [22.0, Color(0.3, 0.65, 1.0, 0.65), true],
	[8.0, Color(0.7, 0.9, 1.0, 0.9), true], [2.6, Color(1.0, 1.0, 1.0, 1.0), false]]
const FORKS := 4

var _from := Vector2(0, -230)  # откуда бьёт: конец палки, от места удара
var _scale := 1.0
var _delay := 0.0              # через сколько ударит
var _pitch := 1.0              # тон треска: у каждой молнии чуть свой
var _sounded := false
var _age := 0.0
var _flash := -1               # какая вспышка сейчас
var _base := PackedVector2Array()  # путь молнии: при повторных вспышках почти тот же
var _bolt: Array[Line2D] = []
var _forks: Array = []         # [слои Line2D]
var _soft: GradientTexture2D   # поперёк линии: прозрачно — светло — прозрачно
var _glow: GradientTexture2D   # круглое пятно света с мягким краем

## Одна молния из конца палки (from) в землю (at). scale — толщина, pitch — тон треска
static func strike(stage: Node, from: Vector2, at: Vector2, scale: float, pitch: float, delay: float = 0.0) -> HeroLightning:
	var fx := HeroLightning.new()
	fx._pitch = pitch
	fx._from = from - at
	fx._scale = scale
	fx._delay = delay
	fx.z_index = 14
	fx.visible = false
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	fx.material = glow
	stage.add_child(fx)
	fx.global_position = at
	return fx

func _ready() -> void:
	_soft = _gradient(GradientTexture2D.FILL_LINEAR, Vector2(0.5, 0.0), Vector2(0.5, 1.0),
		[0.0, 0.5, 1.0], [Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	_glow = _gradient(GradientTexture2D.FILL_RADIAL, Vector2(0.5, 0.5), Vector2(1.0, 0.5),
		[0.0, 0.35, 1.0], [Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var taper := Curve.new()  # у палки тонко, у земли толще
	taper.add_point(Vector2(0.0, 0.3))
	taper.add_point(Vector2(0.75, 0.9))
	taper.add_point(Vector2(1.0, 1.0))
	for layer in LAYERS:
		_bolt.append(_line(layer[0] * _scale, layer[1], taper, layer[2]))
	var thin := Curve.new()
	thin.add_point(Vector2(0.0, 1.0))
	thin.add_point(Vector2(1.0, 0.2))
	for i in FORKS:
		var fork: Array[Line2D] = []
		for layer in LAYERS.slice(1):
			fork.append(_line(maxf(layer[0] * 0.5 * _scale, 1.4), layer[1], thin, layer[2]))
		_forks.append(fork)
	_base = _arc()

func _gradient(fill: int, from: Vector2, to: Vector2, offsets: Array, colors: Array) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array(offsets)
	texture.gradient.colors = PackedColorArray(colors)
	texture.fill = fill
	texture.fill_from = from
	texture.fill_to = to
	texture.width = 64
	texture.height = 64
	return texture

func _line(width: float, color: Color, curve: Curve, soft: bool) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.width_curve = curve
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND if width < 30.0 else Line2D.LINE_CAP_NONE  # широкое не уходит под землю
	line.antialiased = true
	line.use_parent_material = true
	if soft:  # мягкий край: градиент поперёк линии
		line.texture = _soft
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	add_child(line)
	return line

func _process(delta: float) -> void:
	_age += delta
	var t := _age - _delay
	if t < 0.0:
		return
	if not _sounded:
		_sounded = true
		Sounds.play("Молния", global_position, 0.0, _pitch)
	var last: Array = FLASHES[-1]
	var end: float = last[0] + last[1]
	if t >= end + FADE:
		queue_free()
		return
	var now := -1
	for i in FLASHES.size():
		if t >= FLASHES[i][0] and t < FLASHES[i][0] + FLASHES[i][1]:
			now = i
	if now >= 0 and now != _flash:  # новая вспышка: почти там же, изломы чуть дрожат
		_flash = now
		_rebuild()
	visible = now >= 0 or t >= end
	if now >= 0:
		modulate = Color.WHITE
	else:
		var cool := clampf((t - end) / FADE, 0.0, 1.0)
		modulate = Color.WHITE.lerp(COOL, sqrt(cool))
		modulate.a = pow(1.0 - cool, 1.6) * 0.75
	queue_redraw()

# Излом делением пополам: середину каждого отрезка сдвигаем вбок, всё мельче
func _jag(from: Vector2, to: Vector2, depth: int) -> PackedVector2Array:
	var points := PackedVector2Array([from, to])
	for d in depth:
		var next := PackedVector2Array([points[0]])
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var normal := (b - a).orthogonal().normalized()
			next.append((a + b) * 0.5 + normal * randf_range(-1.0, 1.0) * a.distance_to(b) * ROUGH)
			next.append(b)
		points = next
	return points

# Дуга: от палки вверх и в сторону, потом вниз в землю — героя не заслоняет
func _arc() -> PackedVector2Array:
	var lift := Vector2(_from.x * 0.45, _from.y - 60.0)
	var points := PackedVector2Array([_from])
	for i in range(1, 7):
		var k := i / 6.0
		var b := _from.lerp(lift, k).lerp(lift.lerp(Vector2.ZERO, k), k)
		var piece := _jag(points[-1], b, DEPTH)
		piece.remove_at(0)
		points.append_array(piece)
	return points

func _rebuild() -> void:
	var points := PackedVector2Array()
	for i in _base.size():
		var keep := i == 0 or i == _base.size() - 1
		points.append(_base[i] + (Vector2.ZERO if keep else Vector2(randf_range(-1, 1), randf_range(-1, 1)) * SHIVER))
	for i in _bolt.size():  # широкий слой идёт по сглаженному пути: на острых изломах он складывается гранями
		_bolt[i].points = _every(points, [12, 4, 1, 1][i])
	for fork: Array in _forks:
		var from := points[randi_range(points.size() / 4, points.size() - 8)]
		var away := signf(-_from.x) if _from.x != 0.0 else 1.0
		var to := from + Vector2(away * randf_range(20.0, 70.0), randf_range(-25.0, 45.0))
		to.y = minf(to.y, -2.0)  # под землю не уходит
		var branch := _jag(from, to, 3)
		for line: Line2D in fork:
			line.points = branch

func _every(points: PackedVector2Array, step: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, points.size(), step):
		out.append(points[i])
	if out[-1] != points[-1]:
		out.append(points[-1])
	return out

# У земли: мягкое пятно света и короткие разряды по земле
func _draw() -> void:
	var bright := modulate.a
	_spot(Vector2(0, -8), Vector2(200.0, 40.0) * _scale, Color(0.3, 0.7, 1.0, 0.6 * bright))
	_spot(Vector2(0, -4), Vector2(60.0, 22.0) * _scale, Color(0.9, 1.0, 1.0, bright))
	if _flash < 0:
		return
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var arc := _jag(Vector2.ZERO, Vector2(side * randf_range(40.0, 90.0) * _scale, randf_range(-8.0, 3.0)), 3)
		draw_polyline(arc, Color(0.4, 0.7, 1.0, 0.4), 4.0, true)
		draw_polyline(arc, Color(0.95, 1.0, 1.0, 0.9), 1.4, true)

func _spot(at: Vector2, size: Vector2, color: Color) -> void:
	draw_texture_rect(_glow, Rect2(at - size * 0.5, size), false, color)
