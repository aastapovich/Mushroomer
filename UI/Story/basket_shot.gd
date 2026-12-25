class_name BasketShot
extends Node2D
## Конец пути: «Стемнело, и след из монет пропал. В корзине остался один-единственный гриб. Гриб подмигнул.»
## Закатный лес гаснет, корзина стоит к нам спиной, поворачивается — а у гриба лицо. Притворяется спящим, приоткрывает глаз,
## косится по сторонам и подмигивает. Зовёт leave_scene.gd. Темнота до и после — короткая, меньше секунды: так просил автор.
## Гриб и листья — tools/story/basket_wink.py parts, корзина — wicker_basket.gd. Координаты — точки кадра 1280×720.

const ART := "res://Assets/Story/Basket/"
const FOREST := "res://Assets/Story/Wow/back.png"   # тот же лес, что за Лукьяном в крупном плане
const DUSK := [Color(1.25, 1.15, 1.1), Color(0.5, 0.56, 0.78)]   # закат и сумерки
const SHROOM_AT := Vector2(487, 180)
const RIM := Vector2(640, 452)         # середина края корзины
# Пятна на шляпке: место, полуоси, наклон. Последние — на затылке
const CAP := Vector2(121, 114)
const DOTS := [[-70, -52, 17, 13, -30], [-22, -88, 16, 10, -8], [34, -62, 22, 17, 6], [84, -36, 14, 14, 30], [-28, -34, 15, 11, -6], [74, -82, 9, 6, 30], [8, -24, 8, 6, 0], [-100, -18, 9, 10, -20], [56, -12, 11, 7, 8]]
const DOTS_BACK := [[-52, -40, 19, 15, -12], [12, -76, 20, 13, 4], [58, -46, 15, 12, 16], [2, -28, 12, 9, 0], [-24, -66, 8, 6, -10], [30, -14, 9, 6, 6], [-86, -16, 11, 9, -14]]
const NIGHT_AT := Vector2(-200, -160)
const HEAD := Vector2(640, 324)        # под шляпкой: отсюда точки лица
const SIZE := 1.18
const ROOT := Vector2(0, 150)          # вокруг корня гриб качается
const INK := Color(0.055, 0.043, 0.039)
const EYES := [Vector2(-19, 32), Vector2(21, 32)]
const GLINT := Vector2(728, 352)
const FLIES := 30

var _open := [0.0, 0.0]        # глаза: 0 — закрыт, 1 — открыт
var _look := Vector2.ZERO
var _smile: float = 0.0        # 0 — губы сложены, 1 — рот до ушей
var _wink: float = 0.0         # прищур подмигнувшего глаза и бровь
var _hide: float = 1.0         # 1 — сидит пониже
var _lean: float = 0.0
var _glint: float = 0.0
var _time: float = 0.0
var _shroom := Node2D.new()
var _face := Node2D.new()
var _whites: Array[Polygon2D] = []
var _mouth := Polygon2D.new()
var _over := Node2D.new()
var _air := Node2D.new()
var _forest := Sprite2D.new()
var _night := Sprite2D.new()
var _basket := WickerBasket.new()
var _dots := Node2D.new()
var _flies: Array = []
var _moves: Array[Tween] = []  # что сейчас меняется в лице: пробел это обрывает

func _ready() -> void:
	_forest.texture = load(FOREST)
	_forest.modulate = DUSK[0]
	add_child(_forest)
	_night.texture = load(ART + "night.png")   # луч луны ложится поверх леса светом
	_night.centered = false
	_night.position = NIGHT_AT
	_night.scale = Vector2(2, 2)
	_night.modulate.a = 0.25
	_night.material = CanvasItemMaterial.new()
	_night.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(_night)
	_basket.position = RIM
	_basket.turn = PI
	add_child(_basket)
	_basket.inside.position = -RIM
	_basket.inside.add_child(_shroom)
	var base := HEAD + ROOT * SIZE
	var shroom := Sprite2D.new()
	shroom.texture = load(ART + "shroom.png")
	shroom.centered = false
	shroom.scale = Vector2(0.5, 0.5)
	shroom.position = SHROOM_AT - base
	_shroom.add_child(shroom)
	for node in [_dots, _face]:
		node.position = HEAD - base
		node.scale = Vector2.ONE * SIZE
		node.modulate = Color(0.98, 0.87, 0.78)   # тот же свет, что на грибе
		_shroom.add_child(node)
	_dots.draw.connect(_draw_dots)
	_face.draw.connect(_draw_behind)
	for i in 2:
		var white := Polygon2D.new()
		white.color = Color(1.0, 0.98, 0.94)
		white.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var pupil := Node2D.new()
		pupil.draw.connect(_draw_pupil.bind(pupil, i))
		white.add_child(pupil)
		_face.add_child(white)
		_whites.append(white)
	_mouth.color = Color(0.353, 0.09, 0.07)
	_mouth.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var tongue := Node2D.new()
	tongue.draw.connect(func():
		tongue.draw_set_transform(Vector2(2, 77), 0.0, Vector2(1.0, 0.5))
		tongue.draw_circle(Vector2.ZERO, 12.0, Color(0.82, 0.41, 0.353)))
	_mouth.add_child(tongue)
	_face.add_child(_mouth)
	_over.draw.connect(_draw_over)
	_face.add_child(_over)
	_air.draw.connect(_draw_air)
	add_child(_air)
	for i in FLIES:
		_flies.append([Vector2(randfn(660.0, 250.0), randf_range(90, 640)), randf_range(1.0, 2.4), randf() * TAU])
	get_viewport().size_changed.connect(_fit)
	_fit()
	_process(0.0)

## Вся сценка. Титр печатается в два приёма: вторая строка — когда подмигнул
func play(scene: Cutscene, text: String) -> void:
	var dusk := create_tween().set_parallel(true)
	dusk.tween_property(_forest, "modulate", DUSK[1], 4.0)
	dusk.tween_property(_night, "modulate:a", 0.9, 4.0)
	if not await scene.hold(2.4):
		return
	scene.say_until(text, "\n")
	if await _act(scene):
		return
	# пробел: сразу к подмигиванию
	if not scene.skipped:
		for move in _moves:
			move.kill()
		_basket.turn = 0.0
		_open = [1.0, 0.0]
		_look = Vector2(3, 1)
		_hide = 0.0
		_do_wink(scene)
		await scene.hold(1.8)

# true — сыграно до конца
func _act(scene: Cutscene) -> bool:
	_move().tween_property(_basket, "turn", 0.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(scene, 1.9):
		return false
	# приоткрыл один глаз, косится: никто не смотрит?
	_eye(0, 0.5, 0.25)
	if not await _wait(scene, 0.35):
		return false
	_glance(Vector2(-4.5, 1))
	if not await _wait(scene, 0.5):
		return false
	_glance(Vector2(5.5, 1))
	if not await _wait(scene, 0.5):
		return false
	# увидел нас: высунулся, глаза открыты
	_glance(Vector2(1.5, 1))
	_eye(0, 1.0, 0.12)
	_eye(1, 1.0, 0.12)
	_move().tween_property(self, "_hide", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _wait(scene, 0.7):
		return false
	_do_wink(scene)
	await scene.hold(1.9)
	return true

func _do_wink(scene: Cutscene) -> void:
	scene.say_rest()
	Sounds.ui("Гриб_подмигнул")
	_eye(1, 0.0, 0.08)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "_wink", 1.0, 0.12)
	tween.tween_property(self, "_smile", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_lean", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_glint", 1.0, 0.7).from(0.0).set_delay(0.06)

func _eye(i: int, to: float, time: float) -> void:
	_move().tween_method(func(k: float): _open[i] = k, _open[i], to, time)

func _move() -> Tween:
	_moves.append(create_tween())
	return _moves[-1]

func _glance(to: Vector2) -> void:
	_move().tween_property(self, "_look", to, 0.16).set_trans(Tween.TRANS_SINE)

# false — нажали пробел или Esc
func _wait(scene: Cutscene, time: float) -> bool:
	return await scene.hold(time) and not scene._next

func _fit() -> void:
	position = Global.extra_view() / 2.0
	var view := get_viewport_rect().size
	var size := _forest.texture.get_size()
	_forest.position = view / 2.0 - position
	_forest.scale = Vector2.ONE * maxf(view.x / size.x, (view.y - 2.0 * Cutscene.BAR) / size.y) * 1.02

func _process(delta: float) -> void:
	_time += delta
	var breath := sin(_time * 2.1)
	_shroom.position = HEAD + ROOT * SIZE + Vector2(0, 16.0 * _hide)
	_shroom.rotation = deg_to_rad(-2.0 - 4.0 * _lean + 0.5 * sin(_time * 1.3))
	_shroom.scale = Vector2(1.0 - 0.006 * breath, 1.0 + 0.01 * breath)
	# лицо приезжает сбоку вместе с корзиной
	_face.position.x = SIZE * 36.0 * sin(_basket.turn)
	_face.scale.x = SIZE * maxf(cos(_basket.turn), 0.01)
	_face.visible = cos(_basket.turn) > 0.12
	for i in 2:
		_whites[i].visible = _open[i] > 0.12
		if _whites[i].visible:
			_whites[i].polygon = _oval(EYES[i], Vector2(10.6, 12.6 * _open[i]))
		_whites[i].get_child(0).queue_redraw()
	_mouth.visible = _smile > 0.1
	if _mouth.visible:
		_mouth.polygon = _grin()
	for node in [_face, _over, _air, _dots]:
		node.queue_redraw()

func _oval(at: Vector2, half: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 28:
		points.append(at + Vector2.from_angle(i * TAU / 28.0) * half)
	return points

func _grin() -> PackedVector2Array:
	var k := maxf(_smile, 0.0)
	return IzbaFace.curve([Vector2(-20, 60), Vector2(0, 65), Vector2(24, 55), Vector2(16, lerpf(61, 73, k)), Vector2(0, lerpf(66.5, 77, k)), Vector2(-13, lerpf(63, 71, k))], true)

func _draw_dots() -> void:
	for side in [[DOTS, 0.0], [DOTS_BACK, PI]]:
		for dot in side[0]:
			var wide := CAP.x * sqrt(1.0 - pow(dot[1] / CAP.y, 2.0))
			var way: float = asin(clampf(dot[0] / wide, -0.97, 0.97)) + side[1] + _basket.turn
			var near := cos(way) / cos(asin(clampf(dot[0] / wide, -0.97, 0.97)))   # у края шляпки пятно сплющено
			if cos(way) < 0.08:
				continue
			_dots.draw_set_transform(Vector2(wide * sin(way), dot[1]), deg_to_rad(dot[4]) * near)
			var half := Vector2(dot[2] * minf(near, 1.15), dot[3])
			for part in [[Vector2(-1.5, 2.6), half + Vector2(1.5, 1.5), Color(0.353, 0.055, 0.07, 0.5)], [Vector2.ZERO, half, Color(0.949, 0.902, 0.8)], [half * Vector2(0.2, -0.25), half * Vector2(0.6, 0.5), Color(1, 1, 1, 0.6)]]:
				var ring := _oval(part[0], part[1])
				_dots.draw_colored_polygon(ring, part[2])
				ring.append(ring[0])
				_dots.draw_polyline(ring, part[2], 1.0, true)
	_dots.draw_set_transform(Vector2.ZERO)

# Щёки и обводка глаз — под белками
func _draw_behind() -> void:
	for x in [-32.0, 34.0]:
		_face.draw_texture_rect(GasCloud.soft_circle(), Rect2(x - 17, 49, 34, 22), false, Color(0.878, 0.471, 0.353, 0.55))
	for i in 2:
		if _open[i] > 0.12:
			var ring := _oval(EYES[i], Vector2(13.5, 12.6 * _open[i] + 2.9))
			_face.draw_colored_polygon(ring, INK)
			ring.append(ring[0])
			_face.draw_polyline(ring, INK, 1.2, true)

func _draw_pupil(on: Node2D, i: int) -> void:
	var at: Vector2 = EYES[i] + _look
	on.draw_set_transform(at, 0.0, Vector2(0.85, 1.0))
	on.draw_circle(Vector2.ZERO, 8.0, Color(0.227, 0.114, 0.047), true, -1.0, true)
	on.draw_circle(Vector2.ZERO, 5.0, INK, true, -1.0, true)
	on.draw_circle(Vector2(3.5, -4), 2.7, Color.WHITE, true, -1.0, true)
	on.draw_circle(Vector2(-3.5, 4), 1.3, Color(1, 1, 1, 0.67), true, -1.0, true)

func _draw_over() -> void:
	for i in 2:
		var at: Vector2 = EYES[i]
		var side := -1.0 if i == 0 else 1.0
		if _open[i] <= 0.12:   # спит — дуга вниз, подмигнул — с ресничками
			var up := _wink if i == 1 else 0.0
			_line(5.6 if up > 0.5 else 4.4, [at + Vector2(-12, 1), at + Vector2(-4, 6 + up), at + Vector2(6, 6), at + Vector2(13, 1 - 3 * up)])
			if up > 0.5:
				for lash in [[13, 1, 5, 4], [7, 6, 3, 6], [-1, 7, -1, 6]]:
					_line(2.8, [at + Vector2(lash[0], lash[1]), at + Vector2(lash[0] + lash[2], lash[1] + lash[3])])
				_line(2.2, [at + Vector2(-13, 15), at + Vector2(-1, 18), at + Vector2(13, 14)], Color(0.612, 0.337, 0.22))
		elif _open[i] < 0.9:   # веко приоткрытого глаза
			_line(4.4, [at + Vector2(-13, 0), at + Vector2(0, -12.6 * _open[i] - 1.5), at + Vector2(13, 0)])
		var brow: float = maxf(_open[i], _wink * 0.45 if i == 1 else 0.0)
		if brow > 0.05 and brow < 0.75:   # глаз распахнут — бровь ушла под шляпку
			var y := -9.0 - 8.0 * brow
			_line(4.2, [at + Vector2(-12, y + (2 if side < 0 else -1)), at + Vector2(-1, y - 3), at + Vector2(11, y + (-1 if side < 0 else 2))], Color(INK, minf(brow * 3.0, 1.0)))
	if _smile > 0.1:
		var rim := _grin()
		rim.append(rim[0])
		_over.draw_polyline(rim, INK, 3.4, true)
		_line(4.0, [Vector2(-25, 57), Vector2(-20, 60)])
		_line(4.0, [Vector2(24, 55), Vector2(29, 50)])
	else:
		_line(3.8, [Vector2(-10, 62), Vector2(1, 64), Vector2(12, 61)])

func _line(width: float, points: PackedVector2Array, color := INK) -> void:
	_over.draw_polyline(IzbaFace.curve(points, false), color, width, true)
	for end in [points[0], points[points.size() - 1]]:
		_over.draw_circle(end, width / 2.0, color, true, -1.0, true)

# Светлячки и блеск у подмигнувшего глаза
func _draw_air() -> void:
	for fly in _flies:
		var at: Vector2 = fly[0] + Vector2(sin(_time * 0.6 + fly[2]) * 20.0, sin(_time * 0.8 + fly[2] * 2.0) * 13.0)
		var shine := 0.4 + 0.35 * sin(_time * 1.9 + fly[2] * 3.0)
		for ring in 3:
			_air.draw_circle(at, fly[1] * (4.0 - ring * 1.3), Color(1.0, 0.81, 0.5, shine * 0.16), true, -1.0, true)
		_air.draw_circle(at, fly[1] * 0.8, Color(1.0, 0.9, 0.69, shine + 0.2), true, -1.0, true)
	if _glint > 0.0 and _glint < 1.0:
		var k := sin(_glint * PI)
		var star := PackedVector2Array()
		for i in 8:
			star.append(GLINT + Vector2.from_angle(i * TAU / 8.0 + _glint * 0.8 - PI / 2.0) * (24.0 if i % 2 == 0 else 5.0) * k)
		if k > 0.1:
			_air.draw_circle(GLINT, 26.0 * k, Color(1.0, 0.94, 0.75, 0.14), true, -1.0, true)
			_air.draw_circle(GLINT, 15.0 * k, Color(1.0, 0.94, 0.75, 0.2), true, -1.0, true)
			_air.draw_colored_polygon(star, Color(1.0, 0.97, 0.88))
