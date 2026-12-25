class_name IzbaFace
extends Node2D
## Лицо Лукьяна крупно: веки, взгляд, брови, рот, щёки и усы двигаются сами по себе, выражения переходят одно в другое.
## Картинки — Assets/Story/Izba, рисует tools/story/izba_alive.py (parts); глаза и рот рисуются здесь по тем же числам.
## Точки — от переносицы. Узел стоит на шее: вокруг неё голова и наклоняется.

const INK := Color(0.055, 0.043, 0.039)
const SKIN_LINE := Color(0.612, 0.353, 0.235, 0.86)
const BAG := Color(0.659, 0.384, 0.247, 0.67)
const LID := Color(0.812, 0.588, 0.439)
const LIP := Color(0.812, 0.478, 0.4)
const LIP_LIGHT := Color(0.941, 0.659, 0.573, 0.75)
const MOUTH := Color(0.29, 0.082, 0.071)
const TONGUE := Color(0.784, 0.376, 0.306)
const TEETH := Color(0.957, 0.918, 0.824)
const NECK := Vector2(4, 120)
const EYES := [[-31.0, 18.0, -1.0], [40.0, 16.5, 1.0]]   # середина, полширины, к какому виску
const WHISKS := Vector2(7, 38)
const NOSE := Vector2(8, 30)
const BROWS := [Vector2(-34, -38), Vector2(42, -38)]
const CHEEKS := [Vector2(-46, 40), Vector2(62, 40)]
const SPOTS := {  # левый верхний угол частей в кадре: печатает генератор
	"head": Vector2(534, 167), "hair": Vector2(541, 138), "wrinkles": Vector2(595, 211), "frown": Vector2(630, 247), "blush": Vector2(558, 295), "beard": Vector2(544, 292), "nose": Vector2(606, 267),
	"brow_0": Vector2(566, 241), "whisk_0": Vector2(564, 315), "cheek_0": Vector2(550, 302), "brow_1": Vector2(650, 240), "whisk_1": Vector2(633, 315), "cheek_1": Vector2(666, 302)}
const HERO := Vector2(634, 292)
const MIRROR := 11.4             # радиус отражения в зрачке
# Выражения. lid — верхние веки (0 — открыты, 1 — закрыты, меньше нуля — распахнуты), low — нижние; brow — подъём бровей, turn — их наклон;
# рот: mw — ширина, mo — открыт, mc — уголки вверх; must — усы вверх. Чего нет — как в «спокоен»
const CALM := {"lid": Vector2.ZERO, "low": Vector2.ZERO, "brow": Vector2.ZERO, "turn": Vector2.ZERO, "mw": 30.0, "mo": 0.0, "mc": 3.0, "teeth": 0.0,
	"pout": 0.0, "puff": 0.0, "jaw": 0.0, "must": Vector2.ZERO, "tilt": 0.0, "dy": 0.0, "blush": 0.0}
const POSES := {
	"calm": {},
	"dreamy": {"lid": Vector2(0.1, 0.1), "low": Vector2(0.4, 0.4), "brow": Vector2(3, 3), "turn": Vector2(2, 2), "mw": 33.0, "mc": 7.0, "must": Vector2(1.5, 1.5)},
	"happy": {"lid": Vector2(0.12, 0.12), "low": Vector2(0.75, 0.75), "brow": Vector2(5, 3), "turn": Vector2(2, 2), "mw": 36.0, "mo": 7.0, "mc": 10.0, "teeth": 0.6, "jaw": 4.0, "must": Vector2(3, 3), "blush": 0.5},
	"smug": {"lid": Vector2(0.1, 0.1), "low": Vector2(0.78, 0.78), "brow": Vector2(9, 1), "turn": Vector2(3, 0), "mw": 36.0, "mo": 7.0, "mc": 10.0, "teeth": 0.6, "jaw": 4.0, "must": Vector2(4, 4), "tilt": 2.0, "blush": 0.4},
	"curious": {"lid": Vector2(-0.25, -0.25), "brow": Vector2(4, 4), "mw": 25.0, "mc": 1.0},
	"wary": {"lid": Vector2(0.42, 0.1), "low": Vector2(0.5, 0.2), "brow": Vector2(-6, 8), "turn": Vector2(9, -4), "mw": 24.0, "mc": -2.0, "must": Vector2(-2, 2), "tilt": -3.0},
	"amazed": {"lid": Vector2(-1, -1), "low": Vector2(-0.6, -0.6), "brow": Vector2(11, 11), "turn": Vector2(3, 3), "mw": 15.0, "mo": 16.0, "mc": 0.0, "jaw": 14.0, "must": Vector2(1, 1)},
	"wow": {"lid": Vector2(-1.75, -1.75), "low": Vector2(-0.9, -0.9), "brow": Vector2(13, 13), "turn": Vector2(4, 4), "mw": 17.0, "mo": 25.0, "mc": 0.0, "jaw": 22.0, "must": Vector2(2.5, 2.5), "tilt": -3.0},
	"angry": {"lid": Vector2(0.3, 0.3), "low": Vector2(0.45, 0.45), "brow": Vector2(-8, -8), "turn": Vector2(15, 15), "mw": 29.0, "mo": 5.0, "mc": -7.0, "teeth": 1.0, "jaw": 1.0, "must": Vector2(-1.6, -1.6), "blush": 0.8},
	"puffed": {"lid": Vector2(0.03, 0.03), "low": Vector2(0.14, 0.14), "brow": Vector2(-4, -4), "turn": Vector2(7, 7), "mw": 9.0, "mo": 1.0, "mc": 0.0, "pout": 0.5, "puff": 1.0, "must": Vector2(1.5, 1.5), "dy": -3.5, "blush": 1.0},
	"blowing": {"lid": Vector2(0.6, 0.6), "low": Vector2(0.6, 0.6), "brow": Vector2(-2, -2), "turn": Vector2(2, 2), "mw": 10.0, "mo": 8.0, "mc": 0.0, "pout": 1.0, "jaw": 4.0, "must": Vector2(5, 5), "dy": 3.0},
	"oops": {"lid": Vector2(-0.5, -0.5), "brow": Vector2(7, 7), "turn": Vector2(2, 2), "mw": 20.0, "mc": -2.0, "must": Vector2(-1, -1)},
	"tired": {"lid": Vector2(0.52, 0.52), "brow": Vector2(-1, -1), "turn": Vector2(-7, -7), "mw": 25.0, "mc": -6.0, "pout": 0.3, "must": Vector2(-2.5, -2.5), "dy": 4.0},
}

# Крупный план (wow_shot.gd) подставляет свои картинки
var art := Izba.ART
var detail: float = 2.0          # точек картинки на точку рисунка
var spots := SPOTS
var mirror: Texture2D            # что отражается в глазах

# Это добавляет к выражению сценка
var look := [Vector2.ZERO, Vector2.ZERO]   # куда глядит каждый глаз
var lift: float = 0.0            # ещё подъём бровей
var sniff: float = 0.0           # 1 — нос сморщен, усы ходят ходуном
var push: float = 0.0            # рукав сдвигает нос
var whisk := Vector2.ZERO        # гоняет усами
var blink: float = 0.0           # 1 — глаза закрыты

var now := CALM.duplicate()
var _from := CALM.duplicate()
var _to := CALM.duplicate()
var _k: float = 1.0
var _speed: float = 1.0
var _time: float = 0.0
var _parts := {}
var _whites: Array[Polygon2D] = []
var _open := [true, true]
var _iris: Texture2D
var _beard: Texture2D
var _lips := Node2D.new()
var _inside := Polygon2D.new()
var _rim := Node2D.new()
var _lids := Node2D.new()
var _hair := Node2D.new()
var _bone := Node2D.new()

func _ready() -> void:
	_bone.position = -NECK
	add_child(_bone)
	_iris = load(art + "iris.png")
	_beard = load(art + "beard.png")
	for name in ["head", "blush"]:
		_part(name, Vector2.ZERO)
	_part("wrinkles", Vector2.ZERO)
	_part("frown", Vector2.ZERO)
	_part("hair", Vector2.ZERO)
	for i in 2:
		var white := Polygon2D.new()
		white.color = Color(1.0, 0.98, 0.941)
		white.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW   # зрачок не выходит за глаз
		var inner := Node2D.new()
		inner.draw.connect(_draw_iris.bind(inner, i))
		white.add_child(inner)
		_bone.add_child(white)
		_whites.append(white)
	_lids.draw.connect(_draw_lids)
	_bone.add_child(_lids)
	_hair.draw.connect(_draw_beard)
	_bone.add_child(_hair)
	for i in 2:
		_part("cheek_%d" % i, CHEEKS[i])
	_lips.draw.connect(_draw_lips)
	_bone.add_child(_lips)
	_inside.color = MOUTH
	_inside.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var teeth := Node2D.new()
	teeth.draw.connect(_draw_teeth.bind(teeth))
	_inside.add_child(teeth)
	_bone.add_child(_inside)
	_rim.draw.connect(_draw_rim)
	_bone.add_child(_rim)
	for i in 2:
		_part("whisk_%d" % i, WHISKS)
	_part("nose", NOSE)
	for i in 2:
		_part("brow_%d" % i, BROWS[i])
	_process(0.0)

func _part(name: String, pivot: Vector2) -> void:
	var node := Node2D.new()
	var picture := Sprite2D.new()
	picture.texture = load(art + name + ".png")
	picture.centered = false
	picture.scale = Vector2.ONE / detail
	picture.position = spots[name] - HERO - pivot
	node.position = pivot
	node.add_child(picture)
	_bone.add_child(node)
	_parts[name] = node

## Сменить выражение за столько секунд
func take(pose: String, time: float = 0.3) -> void:
	_from = now.duplicate()
	_to = CALM.merged(POSES[pose], true)
	_k = 0.0
	_speed = 1.0 / maxf(time, 0.01)

## Надеть поверх лица: шляпу
func wear(thing: Node2D) -> void:
	_bone.add_child(thing)

## Место на лице (точка от переносицы) для того, что на нём сидит
static func spot(at: Vector2) -> Vector2:
	return at - NECK

func _process(delta: float) -> void:
	_time += delta
	if _k < 1.0:
		_k = minf(_k + delta * _speed, 1.0)
		var k := smoothstep(0.0, 1.0, _k)
		for name in now:
			now[name] = lerp(_from[name], _to[name], k)
	var brow: Vector2 = now.brow + Vector2.ONE * (lift - 3.0 * sniff)
	var up := (brow.x + brow.y) / 2.0
	_parts.wrinkles.modulate.a = lerpf(0.42, 1.0, clampf(up / 9.0, 0.0, 1.0))
	_parts.wrinkles.position.y = (9.0 - up) * 0.55
	_parts.frown.modulate.a = clampf(-up / 6.0, 0.0, 1.0)
	_parts.blush.modulate.a = now.blush
	var twitch := sin(_time * 42.0) * sniff
	for i in 2:
		var side: float = EYES[i][2]
		var whisker: Node2D = _parts["whisk_%d" % i]
		var high: float = now.must[i] + whisk[i]
		whisker.rotation = -side * deg_to_rad(high * (2.6 if high > 0.0 else 3.8)) + twitch * 0.05
		whisker.position = WHISKS + Vector2(push * 0.6 + twitch * 1.6, -high * 0.35 - 4.0 * sniff)
		_parts["brow_%d" % i].position = BROWS[i] - Vector2(0, brow[i])
		_parts["brow_%d" % i].rotation = -side * deg_to_rad(now.turn[i])
		var cheek: Node2D = _parts["cheek_%d" % i]
		cheek.visible = now.puff > 0.03
		cheek.scale = Vector2.ONE * (24.0 * now.puff + 6.0) / 30.0
		cheek.position = CHEEKS[i] + Vector2(side * 4.0 * (now.puff - 1.0), 0)
		_whites[i].polygon = _eye(i)
		_whites[i].visible = _open[i]
		_whites[i].get_child(0).queue_redraw()
	_parts.nose.position = NOSE + Vector2(push, -4.0 * sniff)
	_parts.nose.scale = Vector2(1.0 + 0.06 * sniff, 1.0 - 0.08 * sniff)
	var hole := curve(_mouth()[1], true)
	if not Geometry2D.triangulate_polygon(hole).is_empty():
		_inside.polygon = hole
	_inside.get_child(0).queue_redraw()
	_rim.queue_redraw()
	_lids.queue_redraw()
	_hair.queue_redraw()
	_lips.queue_redraw()

# ─── Глаза ───────────────────────────────────────────────────────────────────

# Насколько веки выше и ниже середины глаза, полширины
func _gap(i: int) -> Vector3:
	var lid := lerpf(now.lid[i], 1.15, blink)
	var low: float = now.low[i]
	var top := lerpf(10.5, -3.4, minf(lid, 1.0)) if lid >= 0.0 else 10.5 - lid * 7.0
	var bottom := lerpf(4.5, -2.5, minf(low, 1.0)) if low >= 0.0 else 4.5 - low * 4.0
	return Vector3(top, bottom, EYES[i][1] + maxf(0.0, -lid) * 1.5)

func _upper(i: int) -> PackedVector2Array:
	var x: float = EYES[i][0]
	var gap := _gap(i)
	return [Vector2(x - gap.z, -9), Vector2(x - gap.z * 0.55, -9 - gap.x * 0.82), Vector2(x, -9 - gap.x), Vector2(x + gap.z * 0.55, -9 - gap.x * 0.82), Vector2(x + gap.z, -9)]

func _eye(i: int) -> PackedVector2Array:
	var x: float = EYES[i][0]
	var gap := _gap(i)
	_open[i] = gap.x + gap.y >= 2.4
	if not _open[i]:
		return PackedVector2Array()
	var points := _upper(i)
	points.append_array([Vector2(x + gap.z * 0.5, -9 + gap.y * 0.8), Vector2(x, -9 + gap.y), Vector2(x - gap.z * 0.5, -9 + gap.y * 0.8)])
	return curve(points, true)

func _draw_iris(on: Node2D, i: int) -> void:
	if not _open[i]:
		return
	var at: Vector2 = Vector2(EYES[i][0], -10.4) + look[i]
	if mirror:   # зрачок шире, в нём отражение: справа налево, как в зеркале
		var ring := PackedVector2Array()
		var seen := PackedVector2Array()
		for step in 40:
			var side := Vector2.from_angle(step * TAU / 40.0)
			ring.append(at + side * MIRROR)
			seen.append(Vector2(0.5 - side.x * 0.5, 0.5 + side.y * 0.5))
		on.draw_colored_polygon(ring, Color.WHITE, seen, mirror)
	on.draw_texture_rect(_iris, Rect2(at - _iris.get_size() / detail / 2.0, _iris.get_size() / detail), false)
	on.draw_polyline(curve(_upper(i), false), Color(0.165, 0.094, 0.063, 0.37), 6.4, true)   # тень от века

func _draw_lids() -> void:
	for i in 2:
		var x: float = EYES[i][0]
		var side: float = EYES[i][2]
		var gap := _gap(i)
		var w := gap.z
		var top := _upper(i)
		var fold := -15.5 - gap.x + 3.0 * clampf(maxf(now.lid[i], blink) * 6.0, 0.0, 1.0)
		var skin := top.duplicate()
		skin.append_array([Vector2(x + w * 0.7, fold + 3), Vector2(x, fold - 1), Vector2(x - w * 0.7, fold + 3)])
		_fill(_lids, curve(skin, true), LID)
		top[0] = Vector2(x - w - 1.5, -8)
		top[4] = Vector2(x + w + 1.5, -8)
		_line(_lids, INK, 4.8, top)
		_line(_lids, INK, 2.2, [Vector2(x - w, -8.6), Vector2(x - w * 0.5, -9 + gap.y * 0.8), Vector2(x, -9 + gap.y), Vector2(x + w * 0.5, -9 + gap.y * 0.8), Vector2(x + w, -8.6)])
		for j in 2:   # ресницы
			_line(_lids, INK, 2.2, [Vector2(x + side * (w - 2 + j * 1.5), -10 - j * 2.5), Vector2(x + side * (w + 4 + j * 1.2), -12.5 - j * 3.6)])
		_line(_lids, SKIN_LINE, 2.4, [Vector2(x - w * 0.95, -12 - gap.x * 0.35), Vector2(x - w * 0.5, fold), Vector2(x, fold - 3), Vector2(x + w * 0.5, fold), Vector2(x + w * 0.95, -12 - gap.x * 0.35)])
		var low := clampf(now.low[i], 0.0, 1.0)
		var raise := low * 4.0
		_line(_lids, BAG, 2.6, [Vector2(x - w * 0.8, 2 - raise), Vector2(x - w * 0.2, 7 - raise), Vector2(x + w * 0.4, 7 - raise), Vector2(x + w * 0.9, 1 - raise)])
		var laugh := Color(SKIN_LINE, 0.78 * (0.45 + 0.55 * low))   # лучики у глаз
		for ray in [[-16.0, -6.0], [-9.0, 0.0], [-2.0, 5.0]]:
			_line(_lids, laugh, 2.4, [Vector2(x + side * (w + 6), ray[0]), Vector2(x + side * (w + 11), ray[0] + ray[1] * 0.4), Vector2(x + side * (w + 17), ray[0] + ray[1])])

# ─── Борода и рот ────────────────────────────────────────────────────────────

# Челюсть опускается — борода у рта растягивается, конец съезжает
func _draw_beard() -> void:
	var corner: Vector2 = spots["beard"] - HERO
	var size := _beard.get_size()
	var y := corner.y
	var jaw: float = now.jaw
	for strip in [[44.0, 44.0], [90.0, 90.0 + jaw], [corner.y + size.y / detail, corner.y + size.y / detail + jaw]]:
		var from := y if y <= 44.0 else y + jaw
		var part := Rect2(0, (y - corner.y) * detail, size.x, (strip[0] - y) * detail)
		_hair.draw_texture_rect_region(_beard, Rect2(corner.x, from, size.x / detail, strip[1] - from), part)
		y = strip[0]
	var smile: float = clampf((now.low.x + now.low.y) / 2.0, 0.0, 1.0)
	if smile > 0.1 and now.puff < 0.03:   # складки под поднятыми щеками
		for cheek in [[-46.0, -1.0], [58.0, 1.0]]:
			_line(_hair, Color(SKIN_LINE, 0.8 * smile), 2.8, [Vector2(cheek[0] - cheek[1] * 18, 17), Vector2(cheek[0] - cheek[1] * 2, 11 - 3 * smile), Vector2(cheek[0] + cheek[1] * 14, 15)])

# Губы и что между ними
func _mouth() -> Array:
	var w: float = now.mw
	var o: float = now.mo
	var c: float = now.mc
	var x := 10.0
	var sad := maxf(0.0, -c)
	var y := 60.0 + sad * 0.2
	var low: float = y + 6.0 + o + now.jaw * 0.3 - sad * 0.35
	var pout: float = now.pout * 5.0
	var r := clampf((26.0 - w) / 12.0, 0.0, 1.0) * clampf(o / 8.0, 0.0, 1.0)   # рот кружком
	var e := y - c
	var top := y + 2.0 - sad * 0.8
	var s1 := lerpf(0.72, 0.94, r)
	var s2 := lerpf(0.36, 0.55, r)
	var side := lerpf(e, low + 6.0, lerpf(0.62, 0.42, r))
	var lips := PackedVector2Array([Vector2(x - w, e), Vector2(x - w * 0.5, top), Vector2(x, top), Vector2(x + w * 0.5, top), Vector2(x + w, e), Vector2(x + w * s1 + 2 * r, side),
		Vector2(x + w * s2, low + 7 + pout - 2 * r), Vector2(x, low + 8 + pout), Vector2(x - w * s2, low + 7 + pout - 2 * r), Vector2(x - w * s1 - 2 * r, side)])
	var wide := w * lerpf(0.62, 0.84, r)
	var half := lerpf(e, low, lerpf(0.7, 0.5, r))
	var hole := PackedVector2Array([Vector2(x - w + 3, e + 0.6), Vector2(x - w * 0.5, top - 2), Vector2(x, top - 3), Vector2(x + w * 0.5, top - 2), Vector2(x + w - 3, e + 0.6),
		Vector2(x + wide, half), Vector2(x + w * 0.4, lerpf(lerpf(half, low, 0.75), low - 1.0, r)), Vector2(x, low + 0.6), Vector2(x - w * 0.4, lerpf(lerpf(half, low, 0.75), low - 1.0, r)), Vector2(x - wide, half)])
	return [lips, hole, x, w, e, top, low, pout]

func _draw_lips() -> void:
	var mouth := _mouth()
	var lips := curve(mouth[0], true)
	var line := lips.duplicate()
	line.append(lips[0])
	_lips.draw_polyline(line, INK, 5.0, true)
	_fill(_lips, lips, LIP)
	_lips.draw_polyline(line, LIP, 1.6, true)   # край заливки зубчатый: сглаживаем линией
	_line(_lips, LIP_LIGHT, 2.4, [Vector2(mouth[2] - mouth[3] * 0.25, mouth[6] + 4.4 + mouth[7] * 0.6), Vector2(mouth[2] + mouth[3] * 0.2, mouth[6] + 4.8 + mouth[7] * 0.6)])

func _draw_teeth(on: Node2D) -> void:
	var mouth := _mouth()
	var x: float = mouth[2]
	var w: float = mouth[3]
	var e: float = mouth[4]
	var top: float = mouth[5]
	if now.mo > 9.0:
		on.draw_set_transform(Vector2(x, mouth[6] + 2.0), 0.0, Vector2(w * 0.55, now.mo * 0.38))
		on.draw_circle(Vector2.ZERO, 1.0, TONGUE)
		on.draw_set_transform(Vector2.ZERO)
	var show: float = now.teeth
	if show > 0.05:
		_fill(on, curve([Vector2(x - w, e - 12), Vector2(x + w, e - 12), Vector2(x + w * 0.9, e + 4), Vector2(x + w * 0.4, top + 3 + 4 * show), Vector2(x, top + 4 + 4 * show),
			Vector2(x - w * 0.4, top + 3 + 4 * show), Vector2(x - w * 0.9, e + 4)], true), Color(TEETH, clampf(show * 2.0, 0.0, 1.0)))
		for i in range(-3, 4):
			on.draw_line(Vector2(x + i * w * 0.2, top - 8), Vector2(x + i * w * 0.19, top + 7), Color(0.66, 0.6, 0.47, clampf(show * 2.0, 0.0, 1.0)), 1.4, true)

func _draw_rim() -> void:
	var hole := _inside.polygon
	if hole.size() > 2:
		hole.append(hole[0])
		_rim.draw_polyline(hole, INK, 2.2, true)

# ─── Кисти ───────────────────────────────────────────────────────────────────

## Плавная линия через точки: так же рисует генератор
static func curve(points: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var count := points.size()
	var out := PackedVector2Array()
	for i in (count if closed else count - 1):
		var a := points[(i - 1 + count) % count if closed else maxi(i - 1, 0)]
		var b := points[i]
		var c := points[(i + 1) % count]
		var d := points[(i + 2) % count if closed else mini(i + 2, count - 1)]
		for step in 5:
			out.append(b.bezier_interpolate(b + (c - a) * 0.17, c - (d - b) * 0.17, c, step / 5.0))
	if not closed:
		out.append(points[count - 1])
	return out

func _line(on: Node2D, color: Color, width: float, points: PackedVector2Array) -> void:
	on.draw_polyline(curve(points, false), color, width, true)
	if width > 4.0:
		for end in [points[0], points[points.size() - 1]]:
			on.draw_circle(end, width / 2.0, color, true, -1.0, true)

func _fill(on: Node2D, points: PackedVector2Array, color: Color) -> void:
	if not Geometry2D.triangulate_polygon(points).is_empty():
		on.draw_colored_polygon(points, color)
