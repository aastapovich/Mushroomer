class_name SkeletonRig
extends Node2D
## Скелет из отдельных частей. Только внешний вид: позу берёт из того, что
## играет AnimationPlayer, поэтому поведение и урон не меняются.
## Висит под AnimatedSprite2D (тот прозрачен) и наследует его размер и затухание.

const ART := "res://Assets/Enemy/SkeletonNew/%s.png"
const PX := 0.25            # размер пикселя картинок: 4 px = 1 единица
const BODY_SCALE := 1.5     # масштаб спрайта скелета: в этих единицах заданы огни глаз
const GROUND := 27.0        # земля
const THIGH := 11.5
const SHIN := 11.5
const ARM := 9.5
const STRIDE := 8.0         # половина шага

# Точки крепления внутри картинок (те же числа, что в skeleton_generator.cs)
const PIVOTS := {
	"thigh": Vector2(5, 3), "shin": Vector2(5, 3), "arm": Vector2(5, 3), "forearm": Vector2(6, 3),
	"torso": Vector2(12, 27), "skull": Vector2(15, 13), "eyes": Vector2(15, 13),
	"soul": Vector2(11, 11), "sword": Vector2(7, 7), "shield": Vector2(13, 15),
}
# Порядок рисования: от дальних частей к ближним
const ORDER := ["far_thigh:thigh", "far_shin:shin", "far_arm:arm", "far_forearm:forearm", "soul",
	"torso", "near_thigh:thigh", "near_shin:shin", "shield", "skull", "eyes", "sword", "near_arm:arm", "near_forearm:forearm"]

# Удар: время, кисть, угол меча
const STRIKE := [
	[0.0, Vector2(11, 3), -55.0], [0.28, Vector2(-9, -27), -155.0], [0.46, Vector2(-11, -28), -170.0],
	[0.56, Vector2(22, -3), 22.0], [0.66, Vector2(19, 4), 42.0], [0.82, Vector2(11, 3), -55.0]]

@export var sprite: AnimatedSprite2D
@export var player: AnimationPlayer
@export var eye: Node2D

var phase: float = randf() * TAU   # фаза шага
var squash := Vector2.ONE          # сплющивание от удара (Juice.squash)
var head_offset := Vector2.ZERO    # сдвиг и наклон головы (чих Короля)
var head_tilt: float = 0.0
var near_lift: float = 0.0         # на сколько поднята ближняя и дальняя нога (топот Короля)
var far_lift: float = 0.0
var sword_up: float = 0.0          # 1.0 — меч поднят к небу
var _crown: Sprite2D
var _cape: Sprite2D
var _time: float = randf() * 10.0
var _parts := {}
var _anim: String = ""
var _anim_time: float = 0.0

func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for entry in ORDER:
		var names: PackedStringArray = entry.split(":")
		var art: String = names[-1]
		var part := Sprite2D.new()
		part.texture = load(ART % art)
		part.centered = false
		part.offset = -PIVOTS[art] / PX
		part.scale = Vector2.ONE * PX
		if art in ["eyes", "soul"]:
			part.material = glow
		elif names[0].begins_with("far_"):
			part.modulate = Color(0.6, 0.62, 0.66)  # дальние конечности темнее
		add_child(part)
		_parts[names[0]] = part

# Королевские регалии: корона сидит на черепе, плащ висит за спиной, меч больше
func dress_as_king() -> void:
	_crown = Sprite2D.new()
	_crown.texture = load(ART % "crown")
	_crown.centered = false
	_crown.offset = -Vector2(13, 18) / PX
	_parts["skull"].add_child(_crown)
	set_crown_hop(0.0)
	_cape = Sprite2D.new()
	_cape.texture = load(ART % "cape")
	_cape.centered = false
	_cape.offset = -Vector2(24, 5) / PX
	_cape.scale = Vector2.ONE * PX
	add_child(_cape)
	move_child(_cape, 0)
	_parts["sword"].scale = Vector2.ONE * PX * 1.25

## Где сейчас остриё меча
func sword_tip() -> Vector2:
	pose()  # меч летит быстро: нужна поза этого кадра, а не прошлого
	var sword: Sprite2D = _parts["sword"]
	var blade := sword.get_rect()
	return sword.global_transform * Vector2(blade.end.x, blade.get_center().y)

## Скелет рассыпается: все кости разлетаются, сама кукла прячется до возрождения
func shatter(dir: float, force: float = 1.0) -> void:
	Climb.stop(self)
	Juice.unflash(self)  # иначе кости улетят белыми
	var parts := _parts.values()
	if _cape:
		parts.append(_cape)
	Juice.shatter(parts, dir, force, modulate)
	visible = false

# Корона подпрыгивает над головой на height единиц
func set_crown_hop(height: float) -> void:
	_crown.position = Vector2(-2.6, -7.0 - height) / PX
	_crown.rotation = -0.12 + height * 0.05

func _process(delta: float) -> void:
	_time += delta
	var body := owner as CharacterBody2D
	if body:
		phase += absf(body.velocity.x) * delta / (STRIDE * 4.0 * absf(global_scale.x)) * TAU
	scale = Vector2(-1.0 if sprite.flip_h else 1.0, 1.0) * squash
	position.y = GROUND * (1.0 - squash.y)  # ноги остаются на земле
	modulate = sprite.self_modulate  # окраска Короля
	pose()

func pose() -> void:
	if player.is_playing():
		_anim = player.current_animation
		_anim_time = player.current_animation_position
	var anim := _anim        # доигравшая анимация остаётся на последнем кадре
	var t := _anim_time
	var eyes := eye.position / BODY_SCALE + head_offset
	var walking := anim == "Walk"
	var bob := absf(sin(phase)) * 1.4 if walking else sin(_time * 2.2) * 0.5
	var hip := Vector2(-1.0, 5.5 - bob)
	var hand := Vector2(11, 3) + Vector2(sin(phase) * 2.0 if walking else 0.0, sin(_time * 2.2) * 0.6)
	var sword := -55.0 + (sin(phase) * 5.0 if walking else 0.0)
	var shield := Vector2(13, -2 - bob * 0.5)
	var far_foot := Vector2(-6, GROUND)
	var near_foot := Vector2(5, GROUND)
	var fall := 0.0

	if walking:
		far_foot = _step(phase + PI)
		near_foot = _step(phase)
	elif anim == "Atack":
		var key := _strike(t)
		hand = key[0]
		sword = key[1]
		var lunge := smoothstep(0.44, 0.56, t) * (1.0 - smoothstep(0.66, 0.82, t))
		hip.x += lunge * 4.0 - smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.44, 0.56, t)) * 2.0
		near_foot.x += lunge * 6.0
		shield += Vector2(-lunge * 8.0, lunge * 4.0)
	elif anim in ["Death", "smoke"]:
		fall = smoothstep(0.1, 0.85, t) if anim == "Death" else 1.0

	near_foot += Vector2(near_lift * 0.4, -near_lift)
	far_foot.y -= far_lift
	hand = hand.lerp(Vector2(5, -30), sword_up)
	sword = lerpf(sword, -92.0, sword_up)

	var neck := eyes + Vector2(-5.5, 7.0)
	if fall > 0.0:  # кости осыпаются: каждая часть падает на землю
		hip = hip.lerp(Vector2(-9, GROUND - 3), fall)
		eyes.y = minf(eyes.y, GROUND - 7.0)
		neck = neck.lerp(Vector2(8, GROUND - 4), fall)
		hand = hand.lerp(Vector2(20, GROUND - 2), fall)
		sword = lerpf(sword, 4.0, fall)
		shield = shield.lerp(Vector2(-20, GROUND - 6), fall)
		near_foot.x += fall * 9.0
		far_foot.x -= fall * 9.0

	_bone("torso", hip, (neck - hip).angle() + PI / 2.0)
	_parts["torso"].scale.y = PX * clampf(hip.distance_to(neck) / 22.0, 0.75, 1.15)
	_place("soul", hip.lerp(neck, 0.62))
	_parts["soul"].scale = Vector2.ONE * PX * (1.0 + sin(_time * 4.0) * 0.12)
	_parts["soul"].modulate.a = 1.0 - fall
	_place("skull", eyes)
	_parts["skull"].rotation = fall * 1.1 + (0.0 if fall > 0.0 else sin(_time * 1.7) * 0.05) + head_tilt
	_place("eyes", eyes)
	_parts["eyes"].rotation = _parts["skull"].rotation
	_parts["eyes"].modulate.a = 1.0 - smoothstep(0.7, 1.0, fall)
	var shoulder := hip.lerp(neck, 0.86)
	if _cape:
		_cape.position = shoulder
		_cape.rotation = (0.16 if walking else 0.0) + sin(_time * 2.0) * 0.05
		_cape.scale.y = PX * lerpf(1.0, 0.3, fall)
	_limb("far_thigh", "far_shin", hip + Vector2(-1, 0), far_foot - Vector2(0, 2), THIGH, SHIN, -1.0)
	_limb("near_thigh", "near_shin", hip + Vector2(1, 0), near_foot - Vector2(0, 2), THIGH, SHIN, -1.0)
	_parts["far_shin"].rotation = minf(_parts["far_shin"].rotation, 0.9)
	_limb("far_arm", "far_forearm", shoulder + Vector2(2, 0), shield, ARM, ARM, 1.0)
	_limb("near_arm", "near_forearm", shoulder + Vector2(-2, 0), hand, ARM, ARM, 1.0)
	_place("shield", shield)
	_parts["shield"].rotation = fall * 1.3
	# Меч в кисти, а не в заданной точке: рука может не дотянуться
	var fore: Sprite2D = _parts["near_forearm"]
	_place("sword", fore.position + Vector2(0, ARM + 0.8).rotated(fore.rotation))
	_parts["sword"].rotation = deg_to_rad(sword)

func _step(p: float) -> Vector2:
	return Vector2(cos(p) * STRIDE, GROUND - maxf(0.0, -sin(p)) * 4.5)

func _strike(t: float) -> Array:
	for i in range(1, STRIKE.size()):
		if t <= STRIKE[i][0]:
			var a: Array = STRIKE[i - 1]
			var b: Array = STRIKE[i]
			var k := smoothstep(a[0], b[0], t)
			return [a[1].lerp(b[1], k), lerpf(a[2], b[2], k)]
	return [STRIKE[-1][1], STRIKE[-1][2]]

func _place(part: String, at: Vector2) -> void:
	_parts[part].position = at

func _bone(part: String, at: Vector2, angle: float) -> void:
	_parts[part].position = at
	_parts[part].rotation = angle

# Двухзвенная конечность: сгиб находится по теореме косинусов
func _limb(upper: String, lower: String, from: Vector2, to: Vector2, a: float, b: float, bend: float) -> void:
	var dir := to - from
	var d := clampf(dir.length(), absf(a - b) + 0.01, a + b - 0.01)
	var corner := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var angle := dir.angle() + corner * bend
	var joint := from + Vector2.from_angle(angle) * a
	_bone(upper, from, angle - PI / 2.0)
	_bone(lower, joint, (from + dir.normalized() * d - joint).angle() - PI / 2.0)
