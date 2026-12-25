class_name LimpingKingRig
extends Node2D
## Хромой Король из отдельных частей. Только внешний вид: что делать, решает limping_king.gd.
## Ноль — земля под ногами, нарисован лицом вправо. Числа — в точках рисунка, части режет tools/kinghouse/limping_king_generator.py.
## Больная нога в лубке не гнётся: он переставляет её вместе с бадиком, а здоровой быстро подшагивает.

signal stepped(stick: bool)    # ступил здоровой ногой или стукнул бадиком

const ART := "res://Assets/Enemy/LimpingKing/%s.png"
const SIZE := 0.4              # во сколько раз рисунок крупнее игры
# Левый верхний угол каждой части на рисунке: печатает генератор
const SPOTS := {"cape": Vector2(-165, -333), "far_upper": Vector2(-110, -310), "far_fore": Vector2(-111, -253), "bad_leg": Vector2(-126, -170), "thigh": Vector2(-14, -171), "shin": Vector2(5, -101), "shoe": Vector2(-6, -73), "torso": Vector2(-100, -346), "skull": Vector2(-23, -432), "eyes": Vector2(14, -392), "crown": Vector2(-41, -495), "stick": Vector2(74, -268), "near_upper": Vector2(-11, -315), "near_fore": Vector2(45, -279)}
# Сустав, вокруг которого часть вертится. Порядок — от дальних к ближним
const PIVOTS := {"cape": Vector2(-20, -312), "far_upper": Vector2(-46, -292), "far_fore": Vector2(-93, -238), "bad_leg": Vector2(-40, -152),
	"thigh": Vector2(8, -152), "shin": Vector2(40, -86), "shoe": Vector2(26, -20), "torso": Vector2(-12, -165), "skull": Vector2(20, -300),
	"eyes": Vector2(20, -300), "crown": Vector2(30, -396), "stick": Vector2(104, -250), "near_upper": Vector2(8, -296), "near_fore": Vector2(58, -253)}
const PELVIS := Vector2(-12, -165)
const ANKLE := Vector2(26, -20)
const HAND := Vector2(100, -254)
const FAR_HAND := Vector2(-58, -192)
const STICK := 266.0           # от набалдашника до железки
const STICK_REST := 88.3       # куда смотрит нарисованный бадик, градусы
const TIP_Y := 12.0
const EYE := Vector2(52, -356)
const STRIDE := 115.0          # точек рисунка на два шага
const HEAVE := 0.6             # сколько заносит бадик, секунд
const STRIKE := 0.84           # когда бадик бьёт
# Замах и удар: время, кисть, куда смотрит бадик, наклон тела
const SWING := [[0.0, Vector2(100, -254), 88.0, 0.05], [0.3, Vector2(72, -345), -50.0, -0.08], [HEAVE, Vector2(-2, -388), -140.0, -0.2],
	[0.72, Vector2(-10, -388), -158.0, -0.24], [STRIKE, Vector2(98, -226), 34.0, 0.28], [0.95, Vector2(94, -196), 47.0, 0.36], [9.0, Vector2(94, -196), 47.0, 0.36]]

enum Pose { STAND, SWING, KNEEL, KNOCK }

var facing: float = 1.0        # куда смотрит: -1 влево, 1 вправо
var pace: float = 0.0          # с какой скоростью идёт
var squash := Vector2.ONE      # сплющивание от удара (Juice.squash)
var crown_hop: float = 0.0     # корона подпрыгнула на столько
var pose_time: float = 0.0     # сколько длится поза

var _pose: Pose = Pose.STAND
var _time: float = randf() * 10.0
var _steps: float = 0.0        # шаги: целое число — полный круг
var _going: float = 0.0        # 1 — идёт, 0 — стоит
var _parts := {}
var _now := {}                 # где тело сейчас
var _from := {}                # откуда перетекает в новую позу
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
		if part_name == "eyes":
			part.material = glow
		add_child(part)
		_parts[part_name] = part
	for part_name in ["stick", "near_upper", "near_fore"]:
		move_child(_parts[part_name], -1)
	_now = _stand()
	_apply(_now)

## Новая поза: тело перетекает в неё за time секунд
func take(pose: Pose, time: float = 0.2) -> void:
	_from = _now
	_pose = pose
	_blend = 0.0
	_blend_time = time
	pose_time = 0.0

## Где глаза и конец бадика, в координатах игры
func eye_at() -> Vector2:
	return to_global(_parts["eyes"].transform * (EYE - PIVOTS["eyes"]))

func stick_tip() -> Vector2:
	return to_global(_now.hand + Vector2.from_angle(deg_to_rad(_now.stick)) * STICK)

## Рассыпается: все кости и бадик разлетаются
func shatter(dir: float, force: float) -> void:
	Juice.unflash(self)        # иначе кости улетят белыми
	Juice.shatter(_parts.values(), dir, force)
	visible = false

func _process(delta: float) -> void:
	_time += delta
	pose_time += delta
	_going = move_toward(_going, 1.0 if absf(pace) > 1.0 else 0.0, delta * 4.0)
	var before := _steps
	_steps += absf(pace) * delta / (STRIDE * SIZE)
	if _pose == Pose.STAND and _going > 0.3:
		if floori(_steps) != floori(before):
			stepped.emit(false)
		if floori(_steps + 0.5) != floori(before + 0.5):
			stepped.emit(true)
	scale = Vector2(facing, 1.0) * SIZE * squash
	_blend = minf(_blend + delta / _blend_time, 1.0)
	var goal := {}
	match _pose:
		Pose.STAND: goal = _stand()
		Pose.SWING: goal = _swing()
		Pose.KNEEL: goal = _kneel()
		Pose.KNOCK: goal = _knock()
	if _blend < 1.0:
		var k := smoothstep(0.0, 1.0, _blend)
		for key in goal:
			goal[key] = lerp(_from[key], goal[key], k)
	_now = goal
	_apply(_now)

# ─── Позы ────────────────────────────────────────────────────────────────────

# Стоит или идёт: бадик с больной ногой, потом здоровая
func _stand() -> Dictionary:
	var p := fposmod(_steps, 1.0)
	var good := _foot(p, 0.62) * _going
	var bad := _foot(fposmod(p + 0.5, 1.0), 0.56) * _going
	var tip := _foot(fposmod(p + 0.46, 1.0), 0.56) * _going
	var breath := sin(_time * 2.2)
	var dip := (5.0 + 9.0 * cos(TAU * (p - 0.28))) * _going          # на здоровой ноге приседает
	var lurch := cos(TAU * (p - 0.78)) * _going                      # на бадик наваливается
	var hand := HAND + Vector2(tip.x * 0.3 + lurch * 5.0, 0.0)
	var foot := Vector2(112.0 + tip.x, TIP_Y - tip.y * 0.6)
	hand.y = foot.y - sqrt(STICK * STICK - (foot.x - hand.x) ** 2)   # бадик не гнётся и в землю не уходит
	return {"body": Vector2(lurch * 4.0, dip + breath * 1.2), "lean": 0.04 * _going + 0.07 * lurch + breath * 0.008,
		"ankle": ANKLE + Vector2(good.x, -good.y), "shoe": -good.y * 0.012, "leg": bad.x * -0.0066, "lift": bad.y * 0.45,
		"hand": hand, "stick": rad_to_deg((foot - hand).angle()), "far": FAR_HAND + Vector2(0, breath * 2.0),
		"head": 0.06 * lurch + sin(_time * 1.7) * 0.025, "cape": -0.10 * _going - 0.03 * lurch + sin(_time * 1.9) * 0.025}

# Где стопа относительно тела: duty — какую часть круга стоит на земле. y — насколько поднята
func _foot(p: float, duty: float) -> Vector2:
	if p < duty:
		return Vector2(STRIDE * (duty * 0.5 - p), 0.0)
	var k := (p - duty) / (1.0 - duty)
	return Vector2(STRIDE * duty * lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, k)), sin(k * PI) * 17.0)

# Заносит бадик за голову и бьёт сверху
func _swing() -> Dictionary:
	var key := _swing_key(pose_time)
	var up := smoothstep(0.1, HEAVE, pose_time) * (1.0 - smoothstep(0.7, STRIKE, pose_time))
	var hit := smoothstep(0.72, 0.95, pose_time)
	return {"body": Vector2(-10.0 * up + 16.0 * hit, 4.0 * up + 16.0 * hit), "lean": key[2], "ankle": ANKLE + Vector2(6.0 * hit, 0.0), "shoe": 0.0,
		"leg": 0.05 * up, "lift": 0.0, "hand": key[0], "stick": key[1], "far": FAR_HAND + Vector2(-26.0 * up + 10.0 * hit, -40.0 * up),
		"head": -0.12 * up + 0.1 * hit + sin(pose_time * 60.0) * 0.012 * up, "cape": 0.12 * up - 0.3 * hit}

func _swing_key(t: float) -> Array:
	for i in range(1, SWING.size()):
		if t <= SWING[i][0]:
			var a: Array = SWING[i - 1]
			var b: Array = SWING[i]
			var k := smoothstep(a[0], b[0], t)
			return [a[1].lerp(b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k)]
	return SWING[-1].slice(1)

# Опоры нет: здоровое колено на земле, больная нога торчит вперёд, тяжело дышит
func _kneel() -> Dictionary:
	var pant := sin(_time * 7.0)
	return {"body": Vector2(-10, 66.0 + pant * 1.5), "lean": 0.40 + pant * 0.02, "ankle": Vector2(-62, -16), "shoe": 1.25, "leg": -1.27, "lift": 0.0,
		"hand": Vector2(96, -112), "stick": 27.0, "far": Vector2(8, -104), "head": 0.16 + pant * 0.05, "cape": 0.18 + pant * 0.02}

# Стучит бадиком в землю: зовёт мёртвых
func _knock() -> Dictionary:
	var pose := _stand()
	var k := absf(sin(pose_time * PI / LimpingKing.KNOCK_EVERY))
	pose.hand = Vector2(100, -254.0 - 46.0 * k)
	pose.stick = 88.0
	pose.lean = -0.06 * k
	pose.head = -0.14
	pose.far = FAR_HAND + Vector2(-30, -60)
	return pose

# ─── Части по местам ─────────────────────────────────────────────────────────

func _apply(now: Dictionary) -> void:
	var lean: float = now.lean
	var at := func(point: Vector2, turn: float) -> Vector2: return PELVIS + now.body + (point - PELVIS).rotated(turn)
	_put("torso", at.call(PELVIS, 0.0), lean)
	_put("cape", at.call(PIVOTS["cape"], lean), lean * 0.4 + now.cape)
	_parts["cape"].scale.y = clampf(1.0 - now.body.y / 260.0, 0.6, 1.05)
	var turn: float = lean * 0.45 + now.head
	_put("skull", at.call(PIVOTS["skull"], lean), turn)
	_put("eyes", _parts["skull"].position, turn)
	_put("crown", _parts["skull"].position + (PIVOTS["crown"] - PIVOTS["skull"] - Vector2(0, crown_hop)).rotated(turn), turn - crown_hop * 0.008)
	_put("bad_leg", at.call(PIVOTS["bad_leg"], lean * 0.3) + Vector2(0, -now.lift - minf(now.body.y, 14.0)), now.leg)   # не гнётся: на ней он выше
	var ankle: Vector2 = now.ankle
	_limb("thigh", "shin", at.call(PIVOTS["thigh"], lean * 0.3), ankle, ANKLE, -1.0)
	_put("shoe", ankle, now.shoe)
	_limb("near_upper", "near_fore", at.call(PIVOTS["near_upper"], lean), now.hand, HAND, 1.0)
	var far: Vector2 = at.call(now.far, lean) if now.far.x < 0.0 else now.far   # рука держится за бок
	_limb("far_upper", "far_fore", at.call(PIVOTS["far_upper"], lean), far, FAR_HAND, 1.0)
	# Бадик в кисти, а не в заданной точке: рука может не дотянуться
	var fore: Sprite2D = _parts["near_fore"]
	_put("stick", fore.position + (HAND - PIVOTS["near_fore"]).rotated(fore.rotation), deg_to_rad(now.stick - STICK_REST))

func _put(part_name: String, at: Vector2, angle: float) -> void:
	_parts[part_name].position = at
	_parts[part_name].rotation = angle

# Двухзвенная конечность: сгиб находится по теореме косинусов. rest — где её конец на рисунке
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
