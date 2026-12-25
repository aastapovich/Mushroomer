class_name KikimoraRig
extends Node2D
## Кикимора из отдельных частей. Только внешний вид: что делать, решает kikimora.gd.
## Ноль — земля под ногами, нарисована лицом влево. Части рисует tools/kikimora/kikimora_generator.py.

const ART := "res://Assets/Enemy/Kikimora/%s.png"
const PX := 1.25               # картинки мельче рисунка: 0.8 точки на единицу
const SIZE := 0.205            # рисунок высотой около 600 единиц, в игре — 122
const ORIGIN := Vector2(345, 640)
# Левый верхний угол каждой части на рисунке: печатает генератор
const SPOTS := {"back_hair": Vector2(238.8, 161.2), "far_leg": Vector2(247.5, 460.0), "far_arm": Vector2(73.8, 327.5), "near_leg": Vector2(322.5, 468.8), "body": Vector2(243.8, 285.0), "near_arm": Vector2(171.2, 351.2), "prize": Vector2(157.5, 398.8), "belt": Vector2(308.8, 476.2), "head": Vector2(77.5, 3.8), "eyes": Vector2(150.0, 208.8)}
const HIP := Vector2(370, 505)
const NECK := Vector2(280, 320)
const FAR_HIP := Vector2(350, 485)
const NEAR_HIP := Vector2(386, 495)
const FAR_SHOULDER := Vector2(286, 376)
const NEAR_SHOULDER := Vector2(364, 378)
const BELT := [Vector2(296, 480), Vector2(326, 480), Vector2(356, 480)]
const STRIDE := 42.0           # точек дороги на два шага

var facing: float = -1.0       # куда смотрит: -1 влево, 1 вправо
var pace: float = 0.0          # с какой скоростью бежит
var reach: float = 0.0         # 1 — обе руки вытянуты вперёд: хватает
var wind: float = 0.0          # 1 — рука занесена для удара
var hurt: float = 0.0          # 1 — отпрянула
var loot: int = 0              # сколько монет украла: первая в лапе, следующие на поясе
var squash := Vector2.ONE      # сплющивание от удара (Juice.squash)

var _time: float = randf() * 10.0
var _phase: float = 0.0
var _parts := {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var body := _joint("body", self, HIP, Vector2.ZERO)
	var hair := _joint("back_hair", body, NECK, HIP)
	hair.show_behind_parent = true
	for limb in [["far_leg", self, FAR_HIP, ORIGIN], ["far_arm", body, FAR_SHOULDER, HIP]]:
		_joint(limb[0], limb[1], limb[2], limb[3]).show_behind_parent = true
	_joint("near_leg", self, NEAR_HIP, ORIGIN)
	move_child(_parts["near_leg"], 0)
	move_child(_parts["far_leg"], 0)
	for i in BELT.size():
		_joint("belt", body, BELT[i], HIP, "belt_%d" % i, Vector2(326, 480))
	_joint("head", body, NECK, HIP)
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_joint("eyes", _parts["head"], NECK, NECK).get_child(0).material = glow
	var arm := _joint("near_arm", body, NEAR_SHOULDER, HIP)
	_joint("prize", arm, NEAR_SHOULDER, NEAR_SHOULDER).show_behind_parent = true
	_parts["body"].position = (HIP - ORIGIN) * SIZE

# Сустав: узел в точке pivot рисунка, внутри картинка. parent_pivot — где на рисунке сустав родителя
func _joint(art: String, parent: Node2D, pivot: Vector2, parent_pivot: Vector2, as_name := "", from := Vector2.INF) -> Node2D:
	var joint := Node2D.new()
	joint.position = (pivot - parent_pivot) * SIZE
	var picture := Sprite2D.new()
	picture.texture = load(ART % art)
	picture.centered = false
	picture.scale = Vector2.ONE * PX * SIZE
	picture.position = (SPOTS[art] - (pivot if from == Vector2.INF else from)) * SIZE
	joint.add_child(picture)
	parent.add_child(joint)
	joint.set_meta("home", joint.position)
	_parts[art if as_name == "" else as_name] = joint
	return joint

func _process(delta: float) -> void:
	_time += delta
	_phase += absf(pace) * delta / STRIDE * TAU
	scale = Vector2(-facing, 1.0) * squash
	var run := minf(absf(pace) / 120.0, 1.0)
	var breath := sin(_time * 2.6)
	var step := sin(_phase)
	var body: Node2D = _parts["body"]
	body.position = (HIP - ORIGIN) * SIZE + Vector2(0, -absf(cos(_phase)) * 3.0 * run + breath * 0.5)
	body.rotation = -0.16 * run - 0.14 * reach + 0.12 * wind + 0.3 * hurt + breath * 0.012
	_parts["near_leg"].rotation = step * 0.62 * run
	_parts["far_leg"].rotation = -step * 0.62 * run
	_parts["head"].rotation = 0.12 * run + 0.10 * reach - 0.12 * hurt + sin(_time * 1.7) * 0.03 + sin(_phase * 2.0) * 0.04 * run
	_parts["back_hair"].rotation = -0.22 * run + sin(_time * 2.1) * 0.03 + sin(_phase * 2.0) * 0.05 * run
	_parts["near_arm"].rotation = 0.42 * reach + 1.35 * wind + step * 0.22 * run + breath * 0.03 + 0.5 * hurt
	_parts["far_arm"].rotation = 0.05 * reach - step * 0.2 * run - breath * 0.04 + 0.7 * hurt
	_parts["prize"].visible = loot > 0
	for i in BELT.size():
		_parts["belt_%d" % i].visible = loot > i + 1
		_parts["belt_%d" % i].rotation = sin(_time * 3.0 + i) * 0.08 + step * 0.35 * run
