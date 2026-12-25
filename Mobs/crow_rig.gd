class_name CrowRig
extends Node2D
## Ворона Бабы-яги из отдельных частей: на ветке и в полёте. Только внешний вид: что делать, решает crow.gd.
## Ноль — под лапами, нарисована лицом влево. Числа — в точках рисунка, части режет tools/crow/crow_generator.py.

const ART := "res://Assets/Enemy/Crow/%s.png"
const HAT := preload("res://Assets/Player/Peasant/hat.png")
const SIZE := 0.205            # во сколько раз рисунок крупнее игры
const DENSITY := 0.7           # точек картинки на единицу рисунка
# Левый верхний угол каждой части: печатает генератор
const SPOTS := {"head_shut": Vector2(-250, -430), "head_open": Vector2(-250, -430), "pupil": Vector2(-20, -20), "sit": Vector2(-160, -280), "fly": Vector2(-130, -280),
	"wing_near": Vector2(-140, -400), "wing_far": Vector2(-320, -320), "claws": Vector2(-40, -80)}
# Где на теле сустав. Порядок — от дальних к ближним
const JOINTS := {"wing_far": Vector2(6, -206), "sit": Vector2.ZERO, "fly": Vector2.ZERO, "head_shut": Vector2(-50, -240), "head_open": Vector2(-50, -240),
	"pupil": Vector2(-90, -295), "wing_near": Vector2(34, -196), "hat": Vector2(32, -62), "claws": Vector2.ZERO}
const OWN_ZERO := ["wing_far", "wing_near", "pupil"]   # нарисованы от своего сустава, а не от лап
const MIDDLE := Vector2(20, -180)
const HAT_WIDE := 232.0        # шляпа — как на герое
const CROWN := Vector2(-66, -318)  # докуда шляпа надета на голову

var facing: float = -1.0       # куда смотрит: -1 влево, 1 вправо
var flying: bool = false
var cawing: bool = false
var glide: float = 0.0         # 1 — крылья сложены для броска
var tilt: float = 0.0          # клювом вниз — больше нуля
var with_hat: bool = false
var look_at_spot := Vector2.ZERO   # куда косится, на карте
var squash := Vector2.ONE      # сплющивание от удара (Juice.squash)

var _parts := {}
var _body := Node2D.new()
var _time: float = randf() * 10.0
var _flap: float = 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_body.position = MIDDLE
	add_child(_body)
	for part_name in JOINTS:
		var part := Sprite2D.new()
		part.centered = false
		part.position = JOINTS[part_name] - MIDDLE
		if part_name == "hat":
			part.texture = HAT
			part.offset = Vector2(-HAT.get_width() / 2.0, 0)
			part.scale = Vector2.ONE * HAT_WIDE / HAT.get_width()
			part.rotation = -0.16
		else:
			part.texture = load(ART % part_name)
			part.offset = (SPOTS[part_name] - (Vector2.ZERO if part_name in OWN_ZERO else JOINTS[part_name])) * DENSITY
			part.scale = Vector2.ONE / DENSITY
		_body.add_child(part)
		_parts[part_name] = part
	_dress()

func _process(delta: float) -> void:
	_time += delta
	_dress()

func _dress() -> void:
	scale = Vector2(-facing, 1.0) * SIZE * squash
	_body.rotation = -tilt if flying else 0.0
	for part_name in ["wing_far", "wing_near", "fly"]:
		_parts[part_name].visible = flying
	_parts["sit"].visible = not flying
	_parts["hat"].visible = with_hat
	_parts["claws"].visible = with_hat and flying
	_parts["head_open"].visible = cawing
	_parts["head_shut"].visible = not cawing
	# Голова: на ветке покачивается, каркая — вытягивается вперёд и вниз
	var nod := sin(_time * 1.7) * 0.05
	if cawing:
		nod = -0.12 + 0.1 * sin(_time * 24.0)
	elif flying:
		nod = tilt * 0.5
	for part_name in ["head_shut", "head_open"]:
		_parts[part_name].rotation = nod
	var gaze := to_local(look_at_spot) - JOINTS["pupil"]
	var eye: Vector2 = JOINTS["pupil"] + gaze.normalized() * Vector2(8, 4) + Vector2(2, 4)
	_parts["pupil"].position = JOINTS["head_shut"] - MIDDLE + (eye - JOINTS["head_shut"]).rotated(nod)
	_parts["pupil"].rotation = nod
	# Шляпа: в полёте в лапах, на ветке — на голове
	var hat: Sprite2D = _parts["hat"]
	hat.offset.y = 0.0 if flying else -HAT.get_height()
	hat.position = (JOINTS["hat"] if flying else JOINTS["head_shut"] + (CROWN - JOINTS["head_shut"]).rotated(nod)) - MIDDLE
	hat.rotation = -0.16 if flying else nod - 0.14
	# Крылья: взмах — это крыло, сплющенное к плечу и вывернутое вниз
	var up := cos(_time * 13.0)
	for part_name in ["wing_far", "wing_near"]:
		var wing: Sprite2D = _parts[part_name]
		wing.scale.y = lerpf(lerpf(-0.6, 1.0, up * 0.5 + 0.5), 0.5, glide) / DENSITY
		wing.rotation = lerpf(up * 0.12, 0.55, glide)
