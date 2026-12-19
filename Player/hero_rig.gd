class_name HeroRig
extends Node2D
## Герой из отдельных частей. Только внешний вид: позу берёт из того, что
## играет AnimationPlayer, поэтому управление и урон не меняются.
## Висит под AnimatedSprite2D (тот прозрачен) и наследует его размер и окраску.

const ART := "res://Assets/Player/HeroNew/%s.png"
const PX := 0.25             # размер пикселя картинок: 4 px = 1 единица
const GROUND := 26.0         # земля
const HIP_Y := 12.2
const TORSO := 10.0
const LEG := 6.5
const ARM := 5.5
const SOLE := 8.0 - LEG      # толщина подошвы
const BLADE := 17.0

# Точки крепления внутри картинок (те же числа, что в hero_generator.cs)
const PIVOTS := {
	"head": Vector2(17, 12), "eyes": Vector2(17, 12), "torso": Vector2(8, 13), "amulet": Vector2(6, 6),
	"cloak": Vector2(15, 3), "arm": Vector2(5, 3), "forearm": Vector2(5, 3), "thigh": Vector2(5, 3),
	"shin": Vector2(5, 3), "sword": Vector2(6, 6), "blade": Vector2(6, 6), "shield": Vector2(9, 9),
}
# Порядок рисования: от дальних частей к ближним
const ORDER := ["cloak", "far_thigh:thigh", "far_shin:shin", "far_arm:arm", "far_forearm:forearm",
	"near_thigh:thigh", "near_shin:shin", "torso", "amulet", "shield", "head", "eyes",
	"sword", "blade", "near_arm:arm", "near_forearm:forearm"]
const GLOWING := ["eyes", "amulet", "blade"]

const REST_HAND := Vector2(5.5, 11.5)
const REST_SWORD := -50.0
# Удары: время, кисть, угол меча, выпад вперёд
const STRIKES := {
	"Atack": [[0.0, REST_HAND, REST_SWORD, 0.0], [0.16, Vector2(-5, -2), -140.0, -1.5], [0.28, Vector2(-6, -3), -165.0, -2.0],
		[0.35, Vector2(11, 3), -5.0, 3.0], [0.41, Vector2(9, 10), 40.0, 3.0], [0.6, REST_HAND, REST_SWORD, 0.0]],
	"Atack1": [[0.0, Vector2(9, 10), 40.0, 1.0], [0.08, Vector2(2, 13), 95.0, 0.0], [0.15, Vector2(11, 5), 0.0, 3.0],
		[0.2, Vector2(8, -4), -70.0, 3.0], [0.3, REST_HAND, REST_SWORD, 0.0]],
	"Atack2": [[0.0, REST_HAND, REST_SWORD, 0.0], [0.12, Vector2(-5, -4), -170.0, -2.0], [0.2, Vector2(-2, -6), -130.0, 0.0],
		[0.27, Vector2(11, 2), 0.0, 5.0], [0.33, Vector2(8, 11), 60.0, 5.0], [0.55, Vector2(8, 11), 55.0, 4.0], [0.8, REST_HAND, REST_SWORD, 0.0]],
	"Atack3": [[0.0, REST_HAND, REST_SWORD, 0.0], [0.3, Vector2(3, -6), -90.0, -1.0], [0.56, Vector2(2, -7), -98.0, -1.5],
		[0.66, Vector2(11, 3), 0.0, 3.0], [0.9, Vector2(11, 3), 0.0, 3.0], [1.4, REST_HAND, REST_SWORD, 0.0]],
}
const TRAIL_WINDOWS := {"Atack": [0.28, 0.46], "Atack1": [0.08, 0.25], "Atack2": [0.2, 0.38]}

@export var sprite: AnimatedSprite2D
@export var player: AnimationPlayer

var phase: float = 0.0       # фаза шага
var _time: float = 0.0
var _parts := {}
var _anim: String = ""
var _anim_time: float = 0.0
var _trail := Polygon2D.new()  # светящийся след меча
var _cloak_lift: float = 0.0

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
		if art in GLOWING:
			part.material = glow
		elif names[0].begins_with("far_"):
			part.modulate = Color(0.6, 0.62, 0.68)  # дальние конечности темнее
		add_child(part)
		_parts[names[0]] = part
	_trail.material = glow
	add_child(_trail)

func _process(delta: float) -> void:
	_time += delta
	var body := owner as CharacterBody2D
	var speed := absf(body.velocity.x) / absf(sprite.global_scale.x) if body else 0.0
	phase += speed * delta / (_stride() * 4.0) * TAU
	var lift := clampf(speed * 0.008, 0.0, 0.7)
	if body and not body.is_on_floor():
		lift = 1.1
	_cloak_lift = lerpf(_cloak_lift, lift, minf(delta * 8.0, 1.0))
	scale.x = -1.0 if sprite.flip_h else 1.0
	pose()

# Половина шага
func _stride() -> float:
	return 8.5 if _anim == "Run" else 5.5

func pose() -> void:
	if player.is_playing():
		_anim = player.current_animation
		_anim_time = player.current_animation_position
	var anim := _anim        # доигравшая анимация остаётся на последнем кадре
	var t := _anim_time
	var breath := sin(_time * 2.6)
	var hip := Vector2(0, HIP_Y + breath * 0.2)
	var lean := 0.04         # наклон туловища, + вперёд
	var nod := breath * 0.03
	var hand := REST_HAND + Vector2(0, breath * 0.4)
	var sword := REST_SWORD
	var shield := Vector2(7.5, 9.5 + breath * 0.3)
	var near_foot := Vector2(2.5, GROUND)
	var far_foot := Vector2(-2.5, GROUND)
	var blade_glow := 0.45 + breath * 0.1
	var fall := 0.0

	match anim:
		"Walk", "Run":
			var running := anim == "Run"
			near_foot = _step(phase, running)
			far_foot = _step(phase + PI, running)
			hip.y += -absf(sin(phase)) * 1.1 + (1.2 if running else 0.6)
			lean = 0.3 if running else 0.1
			nod = -lean * 0.5
			var swing := sin(phase) * (4.0 if running else 2.5)
			hand += Vector2(-swing, -2.0 if running else 0.0)
			sword += swing * 3.0 - (25.0 if running else 0.0)
			shield += Vector2(swing * 0.6 + (1.5 if running else 0.0), -1.0 if running else 0.0)
		"Fall", "Jump":
			hip.y -= 1.0
			near_foot = Vector2(5, GROUND - 5.0)
			far_foot = Vector2(-5, GROUND - 2.0)
			hand = Vector2(-4, 1)
			sword = -120.0
			shield = Vector2(9, 5)
			lean = 0.12
		"Atack", "Atack1", "Atack2", "Atack3":
			var key := _strike(anim, t)
			var lunge: float = key[2]
			hand = key[0]
			sword = key[1]
			hip += Vector2(lunge, absf(lunge) * 0.25)
			lean = lunge * 0.06
			nod = -lean * 0.6
			near_foot.x += maxf(lunge, 0.0) * 1.5
			far_foot.x -= maxf(lunge, 0.0) * 0.8
			shield.x -= maxf(lunge, 0.0) * 1.8
			blade_glow = 0.9
			if anim == "Atack3":  # меч копит свет и выпускает шар
				blade_glow = 0.6 + smoothstep(0.1, 0.6, t) * 1.2 - smoothstep(0.66, 1.1, t) * 1.3
		"Block":
			hip.y += 2.2
			lean = 0.16
			shield = Vector2(8.5, 6.0)
			hand = Vector2(-4, 10)
			sword = -115.0
			near_foot.x += 2.5
			far_foot.x -= 2.5
		"Slide":
			var low := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.65, 0.8, t))
			hip += Vector2(-3.0, 8.5) * low
			lean = -0.75 * low
			nod = 0.5 * low
			near_foot = near_foot.lerp(Vector2(11, GROUND), low)
			far_foot = far_foot.lerp(Vector2(5, GROUND), low)
			hand = hand.lerp(Vector2(-10, 15), low)
			sword = lerpf(sword, -165.0, low)
			shield = shield.lerp(Vector2(4, 13), low)
		"Damage":
			var hit := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.25, 0.4, t))
			lean = -0.4 * hit
			nod = -0.3 * hit
			hip.x -= 2.0 * hit
			hand += Vector2(-5, -7) * hit
			sword -= 50.0 * hit
			shield += Vector2(1, -5) * hit
		"Death":
			fall = smoothstep(0.1, 0.8, t)
			hip = hip.lerp(Vector2(1, GROUND - 2.5), fall)
			lean = -1.5 * fall
			nod = -0.1 * fall
			near_foot = near_foot.lerp(Vector2(13, GROUND), fall)
			far_foot = far_foot.lerp(Vector2(12, GROUND - 0.5), fall)
			hand = hand.lerp(Vector2(-14, GROUND - 1.0), fall)
			sword = lerpf(sword, -178.0, fall)
			shield = shield.lerp(Vector2(13, GROUND - 5.0), fall)
			blade_glow *= 1.0 - fall

	var up := Vector2.UP.rotated(lean)
	var shoulder := hip + up * (TORSO - 1.6)
	var head := hip + up * TORSO + up.rotated(nod) * 4.0 + Vector2(0.6, 0)
	_bone("torso", hip, lean)
	_bone("amulet", hip + Vector2(1.8, -7.4).rotated(lean), 0.0)
	_parts["amulet"].scale = Vector2.ONE * PX * (1.0 + sin(_time * 3.0) * 0.15)
	_parts["amulet"].modulate.a = 1.0 - fall * 0.7
	_bone("head", head, lean * 0.4 + nod - fall * 0.5)
	_bone("eyes", head, _parts["head"].rotation)
	_parts["eyes"].modulate.a = 1.0 - smoothstep(0.6, 1.0, fall)
	_bone("cloak", shoulder + up * 0.8, lean * 0.6 + _cloak_lift + sin(_time * 3.2) * (0.05 + _cloak_lift * 0.1))
	_parts["cloak"].scale.y = PX * (1.0 - fall * 0.5)
	_limb("far_thigh", "far_shin", hip + Vector2(-1.2, 0), far_foot - Vector2(0, SOLE), LEG, -1.0)
	_limb("near_thigh", "near_shin", hip + Vector2(1.2, 0), near_foot - Vector2(0, SOLE), LEG, -1.0)
	_limb("far_arm", "far_forearm", shoulder + Vector2(1.5, 0), shield, ARM, 1.0)
	_limb("near_arm", "near_forearm", shoulder + Vector2(-1.5, 0.3), hand, ARM, 1.0)
	_bone("shield", shield, fall * 1.2)
	# Меч в кисти, а не в заданной точке: рука может не дотянуться
	var fore: Sprite2D = _parts["near_forearm"]
	var grip := fore.position + Vector2(0, ARM + 0.6).rotated(fore.rotation)
	_bone("sword", grip, deg_to_rad(sword))
	_bone("blade", grip, deg_to_rad(sword))
	var bright := maxf(blade_glow, 1.0)
	_parts["blade"].modulate = Color(bright, bright, bright, clampf(blade_glow, 0.0, 1.0))
	_update_trail(anim, t)

# След: веер между недавними положениями клинка, гаснет к хвосту
func _update_trail(anim: String, t: float) -> void:
	var window: Array = TRAIL_WINDOWS.get(anim, [0.0, 0.0])
	_trail.visible = t > window[0] and t < window[1]
	if not _trail.visible:
		return
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var outer_colors := PackedColorArray()
	var inner_colors := PackedColorArray()
	var quads := []
	var fade := 1.0 - smoothstep(window[1] - 0.06, window[1], t)
	for i in 10:
		var key := _strike(anim, maxf(t - i * 0.009, window[0]))
		var dir := Vector2.from_angle(deg_to_rad(key[1]))
		outer.append(key[0] + dir * BLADE)
		inner.append(key[0] + dir * BLADE * 0.45)
		var alpha := (1.0 - i / 9.0) * 0.75 * fade
		outer_colors.append(Color(0.85, 0.97, 1.0, alpha))
		inner_colors.append(Color(0.35, 0.8, 1.0, alpha * 0.25))
		if i < 9:
			quads.append(PackedInt32Array([i, i + 1, i + 11, i + 10]))
	_trail.polygon = outer + inner
	_trail.vertex_colors = outer_colors + inner_colors
	_trail.polygons = quads

func _step(p: float, running: bool) -> Vector2:
	return Vector2(cos(p) * _stride(), GROUND - maxf(0.0, -sin(p)) * (6.0 if running else 3.0))

# Кисть, угол меча и выпад в момент t
func _strike(anim: String, t: float) -> Array:
	var keys: Array = STRIKES[anim]
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var k := smoothstep(a[0], b[0], t)
			return [a[1].lerp(b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k)]
	return keys[-1].slice(1)

func _bone(part: String, at: Vector2, angle: float) -> void:
	_parts[part].position = at
	_parts[part].rotation = angle

# Двухзвенная конечность из равных звеньев: сгиб находится по теореме косинусов
func _limb(upper: String, lower: String, from: Vector2, to: Vector2, length: float, bend: float) -> void:
	var dir := to - from
	var d := clampf(dir.length(), 0.01, length * 2.0 - 0.01)
	var angle := dir.angle() + acos(d / (2.0 * length)) * bend
	var joint := from + Vector2.from_angle(angle) * length
	_bone(upper, from, angle - PI / 2.0)
	_bone(lower, joint, (from + dir.normalized() * d - joint).angle() - PI / 2.0)
