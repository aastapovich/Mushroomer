class_name YagaRig
extends Node2D
## Баба-яга из отдельных частей, в ступе и на ногах. Только внешний вид: что делать, решает yaga.gd.
## Ноль — земля под ступой, нарисована лицом влево. Числа — в точках рисунка, части режет tools/yaga/yaga_generator.py.
## Помело живёт само, а руки тянутся к черенку: кулаки всегда на своих местах.

const ART := "res://Assets/Enemy/Yaga/%s.png"
const SIZE := 0.34             # во сколько раз рисунок крупнее игры
const ZERO := Vector2(330, 640)
# Левый верхний угол каждой части на рисунке: печатает генератор
const SPOTS := {"mortar_back": Vector2(230, 380), "hair": Vector2(256, 139), "leg2": Vector2(131, 390), "torso": Vector2(240, 192), "mortar": Vector2(226, 398), "lamps": Vector2(231, 459), "leg": Vector2(131, 386), "dress": Vector2(234, 331), "skirt": Vector2(192, 334), "head": Vector2(103, 61), "far_upper": Vector2(235, 268), "far_fore": Vector2(173, 305), "broom": Vector2(116, 260), "far_fist": Vector2(159, 291), "near_upper": Vector2(336, 264), "near_fore": Vector2(270, 353), "near_fist": Vector2(257, 369)}
const NEAR_HAND := Vector2(284, 395)   # где кулаки держат черенок
const FAR_HAND := Vector2(186, 317)
# Сустав, вокруг которого часть вертится. Порядок — от дальних к ближним
const PIVOTS := {"mortar_back": ZERO, "hair": Vector2(280, 175), "leg2": Vector2(218, 402), "torso": Vector2(340, 390), "mortar": ZERO, "lamps": ZERO,
	"leg": Vector2(218, 402), "dress": Vector2(335, 350), "skirt": Vector2(340, 390), "head": Vector2(288, 240), "far_upper": Vector2(276, 286), "far_fore": Vector2(250, 356),
	"broom": NEAR_HAND, "far_fist": NEAR_HAND, "near_upper": Vector2(356, 284), "near_fore": Vector2(363, 370), "near_fist": NEAR_HAND}
const HIP := Vector2(340, 390)
const TIP := Vector2(530, 590)         # конец помела
const MORTAR := ["mortar_back", "mortar", "lamps", "skirt"]
const THROW := 0.45            # когда склянка вылетает из руки
const RAISED := 0.5            # помело занесено за спину, замерла
const SWING := 0.8             # пошло вниз
const WHACK := 0.94            # и бьёт
const SWEEP := 0.18            # взмах на лету

enum Pose { FLY, THROW, DIVE, SIT, STAND, WHACK, CALL, RIDE, WHISTLE }

var facing: float = -1.0       # куда смотрит: -1 влево, 1 вправо
var pace: float = 0.0          # с какой скоростью идёт по земле
var tilt: float = 0.0          # наклон вместе со ступой
var squash := Vector2.ONE      # сплющивание от удара (Juice.squash)
var pose_time: float = 0.0     # сколько длится поза
var in_mortar: bool = true
var _sweep: float = -1.0       # сколько длится взмах на лету, -1 — помело ещё занесено

var _pose: Pose = Pose.FLY
var _time: float = randf() * 10.0
var _steps: float = 0.0
var _parts := {}
var _flask := Sprite2D.new()   # склянка в руке перед броском
var _now := {}
var _from := {}
var _blend: float = 1.0
var _blend_time: float = 0.2

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for part_name in PIVOTS:
		var part := Sprite2D.new()
		part.texture = load(ART % part_name)
		part.centered = false
		part.offset = SPOTS[part_name] - PIVOTS[part_name]
		if part_name == "lamps":
			part.material = glow
		add_child(part)
		_parts[part_name] = part
	_flask.material = glow
	_flask.visible = false
	add_child(_flask)
	_now = _fly()
	_dress_up()
	_apply(_now)

func _dress_up() -> void:
	for part_name in MORTAR:
		_parts[part_name].visible = in_mortar
	for part_name in ["dress", "leg2"]:
		_parts[part_name].visible = not in_mortar

## Новая поза: тело перетекает в неё за time секунд
func take(pose: Pose, time: float = 0.25) -> void:
	_from = _now
	_pose = pose
	_blend = 0.0
	_blend_time = time
	pose_time = 0.0
	_sweep = -1.0

## На лету: занесённое помело пошло вниз
func sweep() -> void:
	if _sweep < 0.0:
		_sweep = 0.0

func hold_whistle() -> void:
	_flask.texture = BoneWhistle.ART

## Достаёт склянку: её видно в руке до самого броска
func hold_flask(kind: String) -> void:
	_flask.texture = load(ART % ("flask_" + kind))

func hand_at() -> Vector2:
	return _flask.global_position

func broom_tip() -> Vector2:
	return to_global(_parts["broom"].transform * (TIP - NEAR_HAND))

## Ступа разлетелась на дощечки, дальше — на своих двоих
func lose_mortar(dir: float) -> void:
	Juice.unflash(self)
	Juice.shatter([_parts["mortar_back"], _parts["mortar"]], dir, 1.2)
	drop_mortar()

func drop_mortar() -> void:
	in_mortar = false
	_dress_up()

func _process(delta: float) -> void:
	_time += delta
	pose_time += delta
	if _sweep >= 0.0:
		_sweep += delta
	_steps += absf(pace) * delta / 62.0
	scale = Vector2(-facing, 1.0) * SIZE * squash
	rotation = tilt * facing
	_blend = minf(_blend + delta / _blend_time, 1.0)
	var goal := {}
	match _pose:
		Pose.FLY: goal = _fly()
		Pose.THROW: goal = _throw()
		Pose.DIVE: goal = _dive()
		Pose.SIT: goal = _sit()
		Pose.STAND: goal = _stand()
		Pose.WHACK: goal = _whack()
		Pose.CALL: goal = _call()
		Pose.RIDE: goal = _ride()
		Pose.WHISTLE: goal = _whistle()
	if _blend < 1.0:
		var k := smoothstep(0.0, 1.0, _blend)
		for key in goal:
			goal[key] = lerp(_from[key], goal[key], k)
	_now = goal
	_apply(_now)

# ─── Позы. broom — на сколько повёрнуто помело от нарисованного, free — рука отпустила черенок ───

# Сидит в ступе и подгребает помелом
func _fly() -> Dictionary:
	var row := sin(_time * 2.4)
	return {"body": Vector2(0, sin(_time * 2.4 + 0.6) * 1.5), "lean": -0.03 + row * 0.03, "head": -0.02 * row, "hair": sin(_time * 3.1) * 0.10, "grip": NEAR_HAND + Vector2(row * 7.0, 0),
		"broom": row * 0.11, "free": 0.0, "hand": NEAR_HAND, "leg_at": Vector2(218, 402), "leg": sin(_time * 1.9) * 0.10, "leg2_at": Vector2(236, 402), "leg2": 0.0}

# Отводит руку со склянкой за голову и бросает
func _throw() -> Dictionary:
	var pose := _fly()
	var back := smoothstep(0.0, 0.28, pose_time)
	var out := smoothstep(0.32, THROW, pose_time)
	var home := smoothstep(0.6, 0.85, pose_time)
	pose.free = back * (1.0 - home)
	pose.hand = Vector2(424, 226).lerp(Vector2(248, 262), out)
	pose.lean += 0.10 * back * (1.0 - out) - 0.14 * out * (1.0 - home)
	return pose

# Летит над самой землёй: помело занесено за спину, перед героем — взмах
func _dive() -> Dictionary:
	var pose := _fly()
	var hit := smoothstep(0.0, SWEEP, _sweep)
	pose.lean = lerpf(0.10, -0.26, hit)
	pose.head = lerpf(0.0, 0.16, hit)
	pose.hair = -0.22 + sin(_time * 14.0) * 0.05
	pose.grip = Vector2(296, 340).lerp(Vector2(258, 376), hit)
	pose.broom = lerpf(-1.7 + sin(_time * 26.0) * 0.05, -4.05, hit)
	pose.leg = 0.35
	return pose

# Плюхнулась: сидит на земле, ноги вперёд, в голове звенит
func _sit() -> Dictionary:
	var dizzy := sin(_time * 4.0)
	return {"body": Vector2(20, 208), "lean": 0.10 + dizzy * 0.05, "head": 0.12 * dizzy, "hair": 0.25, "grip": Vector2(300, 392), "broom": -0.55,
		"free": 0.0, "hand": NEAR_HAND, "leg_at": Vector2(290, 392), "leg": 1.42, "leg2_at": Vector2(312, 402), "leg2": 1.52}

# Стоит или ковыляет, опираясь на помело
func _stand() -> Dictionary:
	var going := 1.0 if absf(pace) > 1.0 else 0.0
	var step := sin(_steps * TAU)
	var breath := sin(_time * 2.2)
	return {"body": Vector2(0, 66.0 + absf(step) * -7.0 * going + breath * 1.2), "lean": -0.10 + 0.05 * step * going, "head": 0.06 - 0.04 * step * going, "hair": 0.30 + breath * 0.05,
		"grip": NEAR_HAND + Vector2(4, 0), "broom": -0.24 + 0.07 * step * going, "free": 0.0, "hand": NEAR_HAND, "leg_at": Vector2(300, 424), "leg": -0.12 + 0.34 * step * going,
		"leg2_at": Vector2(340, 424), "leg2": -0.16 - 0.34 * step * going}

# Заносит помело за спину, на миг замирает — и хлопает им перед собой
func _whack() -> Dictionary:
	var pose := _stand()
	var up := smoothstep(0.0, RAISED, pose_time)
	var hit := smoothstep(SWING, WHACK, pose_time)
	var shiver := sin(_time * 38.0) * 0.035 * up * (1.0 - hit)
	pose.broom = lerpf(lerpf(-0.24, -2.0, up) + shiver, -4.22, hit)
	pose.grip = NEAR_HAND.lerp(Vector2(312, 306), up).lerp(Vector2(256, 392), hit)
	pose.lean = 0.22 * up - 0.50 * hit
	pose.head = -0.16 * up + 0.24 * hit
	pose.body += Vector2(10.0 * up - 26.0 * hit, 0.0)
	return pose

# Помело над головой: зовёт подмогу
func _call() -> Dictionary:
	var pose := _stand()
	pose.grip = Vector2(268, 330)
	pose.broom = -2.15 + sin(_time * 9.0) * 0.16
	pose.lean = 0.10
	pose.head = 0.2
	return pose

# Оперлась на помело, другой рукой держит у рта свисток
func _whistle() -> Dictionary:
	var pose := _stand()
	var puff := sin(_time * 7.0)
	pose.free = smoothstep(0.0, 0.25, pose_time)
	pose.hand = Vector2(214, 262) + Vector2(0, puff * 2.0)
	pose.lean = 0.02 + puff * 0.015
	pose.head = 0.10 + puff * 0.02
	pose.hair = 0.1 + sin(_time * 12.0) * 0.08
	return pose

# Верхом на помеле: удирает
func _ride() -> Dictionary:
	return {"body": Vector2(0, 40), "lean": -0.34, "head": 0.24, "hair": -0.1 + sin(_time * 15.0) * 0.06, "grip": Vector2(262, 396), "broom": -0.62 + sin(_time * 6.0) * 0.05,
		"free": 0.0, "hand": NEAR_HAND, "leg_at": Vector2(300, 414), "leg": -0.75, "leg2_at": Vector2(326, 414), "leg2": -0.95}

# ─── Части по местам ─────────────────────────────────────────────────────────

func _apply(now: Dictionary) -> void:
	var lean: float = now.lean
	var at := func(point: Vector2) -> Vector2: return HIP + now.body + (point - HIP).rotated(lean)
	for part_name in ["mortar_back", "mortar", "lamps"]:
		_put(part_name, ZERO, 0.0)
	_put("torso", at.call(PIVOTS["torso"]), lean)
	_put("skirt", at.call(PIVOTS["skirt"]), lean * 0.25)
	_put("dress", at.call(PIVOTS["dress"]), lean * 0.5)
	_put("head", at.call(PIVOTS["head"]), lean * 0.6 + now.head)
	_put("hair", at.call(PIVOTS["head"]) + (PIVOTS["hair"] - PIVOTS["head"]).rotated(lean * 0.6 + now.head), lean * 0.6 + now.hair)
	_put("leg", now.leg_at + now.body, now.leg)
	_put("leg2", now.leg2_at + now.body, now.leg2)
	var grip: Vector2 = at.call(now.grip)
	var turn: float = now.broom + lean
	_put("broom", grip, turn)
	_put("far_fist", grip, turn)
	_limb("far_upper", "far_fore", at.call(PIVOTS["far_upper"]), grip + (FAR_HAND - NEAR_HAND).rotated(turn), FAR_HAND, -1.0)
	var hand: Vector2 = grip.lerp(at.call(now.hand), now.free)
	_limb("near_upper", "near_fore", at.call(PIVOTS["near_upper"]), hand, NEAR_HAND, -1.0)
	_put("near_fist", hand, lerpf(turn, _parts["near_fore"].rotation, now.free))
	var blows := _pose == Pose.WHISTLE and pose_time > 0.2
	_flask.position = hand + (Vector2(-4, -16) if blows else Vector2(0, -14)) - ZERO
	_flask.scale = Vector2(-0.42, 0.42) if blows else Vector2.ONE * 1.15
	_flask.visible = blows or _pose == Pose.THROW and pose_time > 0.12 and pose_time < THROW

func _put(part_name: String, at: Vector2, angle: float) -> void:
	_parts[part_name].position = at - ZERO
	_parts[part_name].rotation = angle

# Двухзвенная рука: сгиб находится по теореме косинусов. rest — где её конец на рисунке
func _limb(upper: String, lower: String, from: Vector2, to: Vector2, rest: Vector2, bend: float) -> void:
	var first: Vector2 = PIVOTS[lower] - PIVOTS[upper]
	var second: Vector2 = rest - PIVOTS[lower]
	var a := first.length()
	var b := second.length()
	var dir := to - from
	var d := clampf(dir.length(), absf(a - b) + 0.01, a + b - 0.01)
	var corner := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var angle := dir.angle() + corner * bend
	var joint := from + Vector2.from_angle(angle) * a
	_put(upper, from, angle - first.angle())
	_put(lower, joint, (from + dir.normalized() * d - joint).angle() - second.angle())
