class_name MushroomRig
extends Node2D
## Гриб из отдельных частей. Только внешний вид: позу берёт из того, что
## играет AnimationPlayer, поэтому поведение и урон не меняются.
## Висит под AnimatedSprite2D (тот прозрачен) и наследует его размер и затухание.

const ART := "res://Assets/Enemy/MushroomNew/%s.png"
const PX := 0.25              # размер пикселя картинок: 4 px = 1 единица
const HIP := Vector2(0, 18.5) # низ ножки гриба
const NECK := -22.0           # где сидит шляпка (от низа ножки)
const STRIDE := 5.0           # половина шага
const GROUND := 26.0          # земля
const EYES := [Vector2(-0.4, -16.6), Vector2(4.2, -16.6)]  # от низа ножки

# Точки крепления внутри картинок (те же числа, что в mushroom_generator.cs)
const PIVOTS := {
	"body": Vector2(12, 26), "eyes": Vector2(12, 26), "cap": Vector2(17, 14), "spots": Vector2(17, 14),
	"arm": Vector2(6, 4), "leg": Vector2(6, 4),
}

@export var sprite: AnimatedSprite2D
@export var player: AnimationPlayer
@export var lights: Node2D

var phase: float = randf() * TAU   # фаза шага
var squash := Vector2.ONE          # сплющивание от удара (Juice.squash)
var cap_hop: float = 0.0           # на сколько подпрыгнула шляпка, когда гриб пускает газ
var _time: float = randf() * 10.0
var _anim: String = ""
var _anim_time: float = 0.0
var _trunk := Node2D.new()         # ножка, лицо, шляпка и руки качаются вместе
var _head := Node2D.new()
var _parts := {}

func _ready() -> void:
	process_priority = 1  # после AnimationPlayer: огни глаз ставим поверх его ключей
	_add(self, "far_leg", "leg")
	_add(self, "near_leg", "leg")
	add_child(_trunk)
	_add(_trunk, "far_arm", "arm")
	_add(_trunk, "body", "body")
	_trunk.add_child(_head)
	_add(_head, "cap", "cap")
	_add(_head, "spots", "spots")
	_add(_trunk, "eyes", "eyes")
	_add(_trunk, "near_arm", "arm")
	for part in ["far_leg", "far_arm"]:
		_parts[part].modulate = Color(0.6, 0.62, 0.66)  # дальние конечности темнее
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_parts["eyes"].material = glow
	_parts["spots"].material = glow

func _add(to: Node2D, part_name: String, art: String) -> void:
	var part := Sprite2D.new()
	part.texture = load(ART % art)
	part.centered = false
	part.offset = -PIVOTS[art] / PX
	part.scale = Vector2.ONE * PX
	to.add_child(part)
	_parts[part_name] = part

## Шляпку сбивает с головы. capped(false) — улетела, capped(true) — снова на месте
func capped(on: bool, dir: float = 0.0) -> void:
	if not on:
		Juice.unflash(self)
		Juice.shatter([_parts["cap"]], dir, 1.1)
	for part in ["cap", "spots"]:
		_parts[part].visible = on

func _process(delta: float) -> void:
	_time += delta
	var body := owner as CharacterBody2D
	if body:
		phase += absf(body.velocity.x) * delta / (STRIDE * 4.0 * absf(sprite.global_scale.x)) * TAU
	scale = Vector2(-1.0 if sprite.flip_h else 1.0, 1.0) * squash
	position.y = GROUND * (1.0 - squash.y)  # ноги остаются на земле
	pose()

func pose() -> void:
	if player.is_playing():
		_anim = player.current_animation
		_anim_time = player.current_animation_position
	var anim := _anim        # доигравшая анимация остаётся на последнем кадре
	var t := _anim_time
	var breath := sin(_time * 2.4)
	var hip := HIP
	var lean := 0.0          # наклон тела, + вперёд
	var squash := 1.0 + breath * 0.02
	var nod := breath * 0.04 # наклон шляпки
	var near_arm := 0.15 + breath * 0.05
	var far_arm := -0.35 - breath * 0.05
	var reach := 1.0         # рука вытягивается в ударе
	var near_leg := -0.08
	var far_leg := 0.08
	var eyes := 1.0
	var cap_drop := Vector2.ZERO
	var fall := 0.0

	if anim == "Run":
		near_leg = sin(phase) * 0.6
		far_leg = -near_leg
		hip.y -= absf(cos(phase)) * 1.2 - 0.8
		lean = 0.12 + sin(phase * 2.0) * 0.03
		squash = 1.0 + cos(phase * 2.0) * 0.03
		nod = -sin(phase * 2.0 + 0.8) * 0.07
		near_arm = -sin(phase) * 0.7
		far_arm = sin(phase) * 0.7
	elif anim == "Atack":    # замах, глаза разгораются, бросок вперёд
		var wind := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.62, 0.71, t))
		var lunge := smoothstep(0.62, 0.71, t) * (1.0 - smoothstep(0.8, 1.0, t))
		lean = -0.3 * wind + 0.38 * lunge
		squash = 1.0 - 0.1 * wind + 0.06 * lunge
		hip.x += -1.5 * wind + 5.0 * lunge
		nod = -0.12 * wind + 0.18 * lunge + sin(t * 60.0) * 0.02 * wind
		near_arm = lerpf(near_arm, 1.5, wind) - 1.9 * lunge
		far_arm = lerpf(far_arm, 1.0, wind) - 1.5 * lunge
		reach = 1.0 + 0.45 * lunge
		near_leg = -0.55 * lunge + 0.2 * wind
		far_leg = 0.6 * lunge
		eyes = 1.0 + 0.5 * wind
	elif anim == "Damage":   # отшатнулся, руки вскинул
		var hit := smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.35, 0.8, t))
		lean = -0.45 * hit
		squash = 1.0 - 0.12 * hit
		nod = -0.25 * hit
		near_arm -= 1.6 * hit
		far_arm -= 1.8 * hit
		near_leg = -0.35 * hit
		eyes = 1.0 - 0.5 * hit
	elif anim == "Death":    # падает на спину, шляпка слетает
		fall = smoothstep(0.0, 0.5, t)
		lean = -1.35 * fall
		hip += Vector2(3.0, 1.5) * fall
		near_leg = -0.9 * fall
		far_leg = -0.5 * fall
		near_arm -= 1.2 * fall
		far_arm -= 1.5 * fall
		cap_drop = Vector2(0, -5.0) * fall
		nod = -0.35 * fall
		eyes = 1.0 - smoothstep(0.25, 0.5, t)

	_trunk.position = hip
	_trunk.rotation = lean
	_trunk.scale = Vector2(1.0 / squash, squash)
	_head.position = Vector2(0, NECK - cap_hop) + cap_drop
	_head.rotation = nod
	_put("far_leg", hip + Vector2(-2.6, -1.0), far_leg)
	_put("near_leg", hip + Vector2(2.8, -0.5), near_leg)
	_put("far_arm", Vector2(3.6, -10.5), far_arm)
	_put("near_arm", Vector2(-3.4, -9.5), near_arm)
	for arm in ["far_arm", "near_arm"]:
		_parts[arm].scale.y = PX * reach
	_parts["eyes"].modulate = Color(eyes, eyes, eyes, minf(eyes, 1.0))
	_parts["spots"].modulate.a = (0.8 + sin(_time * 1.8) * 0.2) * (1.0 - fall)
	_place_eye_light(lights.get_node("PointLight2D2"), EYES[0])
	_place_eye_light(lights.get_node("PointLight2D3"), EYES[1])

func _put(part: String, at: Vector2, angle: float) -> void:
	_parts[part].position = at
	_parts[part].rotation = angle

# Свет глаз следует за лицом; отражает его сам узел Light
func _place_eye_light(eye_light: Node2D, at: Vector2) -> void:
	eye_light.position = sprite.position + (_trunk.transform * at) * sprite.scale
	eye_light.enabled = true
