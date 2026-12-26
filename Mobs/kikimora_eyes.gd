class_name KikimoraEyes
extends Node2D
## Кикимора в засаде: из воды торчит макушка в тине, жёлтые глаза следят за Лукьяном.
## Подошёл близко — ныряет и всплывает дальше по дороге. Пока только смотрит, урона нет.
## Макушку рисует tools/kikimora/kikimora_generator.py

const ART := preload("res://Assets/Enemy/Kikimora/top.png")
const PX := 0.5                # картинка вдвое крупнее
const FAR := 580.0             # где по высоте кадра вода: подальше от настила…
const NEAR := 630.0            # …и у самых брёвен
const SEE := 560.0             # отсюда замечает героя и всплывает
const SCARE := 130.0           # ближе — ныряет
const LEAP := 420.0            # на столько уплывает
const LEAPS := 2               # столько раз провожает, потом уходит совсем
const EYES := [Vector2(-9, -9), Vector2(9, -9)]   # от поверхности воды
const EYE := Color(0.93, 0.94, 0.45)
const GLOW := Color(0.66, 0.86, 0.24)
const RIPPLE := Color(0.63, 0.81, 0.71)

var watch: Node2D              # за кем следит; пусто — за Лукьяном
var _depth: float = randf()    # 0 — далеко, 1 — близко
var _up: float = 0.0           # насколько всплыла: 0 — под водой, 1 — видна вся макушка
var _leaps: int = 0
var _hidden: float = 0.0       # сколько ещё сидеть под водой после нырка
var _blink: float = 2.0
var _look := Vector2.ZERO
var _rings: Array[float] = []  # расходящиеся круги, возраст каждого
var _time: float = randf() * 10.0
var _eyes := Node2D.new()

func _ready() -> void:
	_settle()
	z_index = -2                   # над фоном и тропой, позади героя
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var light := CanvasItemMaterial.new()
	light.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_eyes.material = light
	_eyes.draw.connect(_draw_eyes)
	add_child(_eyes)

func _process(delta: float) -> void:
	var hero: Node2D = watch if watch else Signals.player
	if not is_instance_valid(hero):
		return
	_time += delta
	_hidden = maxf(_hidden - delta, 0.0)
	var gap := hero.global_position.x - global_position.x
	if absf(gap) < SCARE and _up > 0.4 and _hidden == 0.0:
		_dive(-signf(gap))
	var out := _hidden == 0.0 and absf(gap) < SEE and absf(gap) >= SCARE
	_up = move_toward(_up, 1.0 if out else 0.0, delta * (0.8 if out else 3.5))
	_look = _look.lerp(Vector2(clampf(gap / 250.0, -1.0, 1.0) * 1.8, 0.3), 1.0 - exp(-delta * 6.0))
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.5)
	for i in _rings.size():
		_rings[i] += delta
	_rings = _rings.filter(func(age): return age < 1.4)
	if _up > 0.0 or not _rings.is_empty():
		queue_redraw()
		_eyes.queue_redraw()

func _dive(side: float) -> void:
	_rings.append_array([0.0, -0.18, -0.36])
	_hidden = 1.6
	_leaps += 1
	var tween := create_tween()
	tween.tween_interval(1.4)      # круги успевают разойтись на прежнем месте
	if _leaps > LEAPS:
		tween.tween_callback(queue_free)
	else:
		tween.tween_callback(func():
			position.x += side * LEAP * randf_range(0.8, 1.2)
			_settle())

# Каждый раз всплывает на другом расстоянии: дальше — мельче и темнее
func _settle() -> void:
	settle(fposmod(_depth + randf_range(0.35, 0.65), 1.0))

func settle(depth: float) -> void:
	_depth = depth
	position.y = lerpf(FAR, NEAR, _depth)
	scale = Vector2.ONE * lerpf(0.62, 1.15, _depth)
	modulate = Color.WHITE.lerp(Color(0.6, 0.72, 0.72), 1.0 - _depth)

func _draw() -> void:
	for age in _rings:
		if age > 0.0:
			_ring(12.0 + age * 62.0, 0.75 * (1.0 - age / 1.4))
	if _up <= 0.0:
		return
	var bob := sin(_time * 1.7) * 1.2
	_ring(38.0 + sin(_time * 1.7) * 3.0, 0.4 * _up)
	var size := ART.get_size()
	var shown := clampf(size.y * _up + bob - 1.2, 0.0, size.y)   # видно только то, что над водой
	draw_texture_rect_region(ART, Rect2(-size.x * PX / 2.0, -shown * PX, size.x * PX, shown * PX), Rect2(0, 0, size.x, shown))

func _ring(radius: float, alpha: float) -> void:
	var points := PackedVector2Array()
	for i in 33:
		points.append(Vector2.from_angle(i / 32.0 * TAU) * Vector2(radius, radius * 0.16))
	draw_polyline(points, Color(RIPPLE, alpha), 1.2, true)

func _draw_eyes() -> void:
	if _up < 0.75:
		return
	var open := 1.0 if _blink > 0.0 else 0.1
	for eye in EYES:
		var at: Vector2 = eye + Vector2(0, (1.0 - _up) * ART.get_height() * PX)
		for i in 5:
			_eyes.draw_circle(at, 13.0 - i * 2.0, Color(GLOW, 0.07 * open))
		_eyes.draw_set_transform(at, 0.0, Vector2(1.0, 0.75 * open))
		_eyes.draw_circle(Vector2.ZERO, 4.8, EYE)
		_eyes.draw_set_transform(at + _look, 0.0, Vector2(0.36, 0.8 * open))
		_eyes.draw_circle(Vector2.ZERO, 3.6, Color(0.08, 0.12, 0.06))
		_eyes.draw_set_transform(Vector2.ZERO)
