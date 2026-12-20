class_name GasCloud
extends Node2D
## Ядовитый газ из-под ноги Короля или шляпки гриба: расползается и висит над землёй.
## Герой, попавший в облако, 2–3 секунды еле переставляет ноги и медленнее бьёт. Одно облако травит один раз.

const GROW_TIME := 0.55
const LIFE := 3.2
const FADE_TIME := 1.0
const HEIGHT := 115.0
const SLOW_MIN := 2.0         # на сколько секунд герой замедлен, от и до
const SLOW_MAX := 3.0
const PUFFS := 34
const GREENS := [Color(0.35, 0.95, 0.25), Color(0.6, 1.0, 0.3), Color(0.15, 0.65, 0.25), Color(0.75, 0.95, 0.35)]

static var _soft: GradientTexture2D

var _radius: float
var _age: float = 0.0
var _caught: bool = false
var _puffs: Array = []        # [где в облаке (-1..1, 0..1), размер, цвет, фаза]
var _light := PointLight2D.new()

static func release(parent: Node, at: Vector2, radius: float) -> void:
	var cloud := GasCloud.new()
	cloud._radius = radius
	cloud.z_index = 12
	parent.add_child(cloud)
	cloud.global_position = at
	Sounds.play("Газ", at)

func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # газ светится и ночью
	material = glow
	for i in PUFFS:
		var x := lerpf(-1.0, 1.0, (i + randf()) / PUFFS)  # ровно по всей ширине, без комков и дыр
		_puffs.append([Vector2(x, randf() * (1.0 - x * x * 0.6)), randf_range(45.0, 95.0), GREENS.pick_random(), randf() * TAU])
	_light.texture = _soft_circle()
	_light.texture_scale = _radius / 40.0
	_light.color = Color(0.35, 1.0, 0.3)
	_light.position.y = -40.0
	_light.energy = 0.0
	add_child(_light)

static func _soft_circle() -> GradientTexture2D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.width = 64
		_soft.height = 64
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.gradient = Gradient.new()
		_soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return _soft

func _spread() -> float:
	return _radius * (1.0 - pow(1.0 - minf(_age / GROW_TIME, 1.0), 3.0))

func _density() -> float:
	return minf((LIFE - _age) / FADE_TIME, 1.0)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_light.energy = _density() * (0.9 + 0.25 * sin(_age * 9.0))
	queue_redraw()
	var hero = Signals.player
	if _caught or _density() < 0.5 or not is_instance_valid(hero):
		return
	if absf(hero.global_position.x - global_position.x) <= _spread():
		_caught = true
		hero.poison(randf_range(SLOW_MIN, SLOW_MAX))

func _draw() -> void:
	var spread := _spread()
	var density := _density()
	for puff in _puffs:
		var swirl := Vector2(sin(_age * 1.3 + puff[3]) * 14.0, cos(_age * 1.7 + puff[3]) * 8.0)
		var at := Vector2(puff[0].x * spread, -puff[0].y * HEIGHT * (0.4 + 0.6 * spread / _radius) - 12.0) + swirl
		var size: float = puff[1] * (0.5 + 0.5 * spread / _radius) * (1.0 + 0.12 * sin(_age * 2.2 + puff[3]))
		draw_texture_rect(_soft_circle(), Rect2(at - Vector2(size, size * 0.8), Vector2(size * 2.0, size * 1.6)), false, Color(puff[2], 0.3 * density))
	for i in 14:  # пузыри всплывают и лопаются
		var rise := fmod(_age * 0.7 + i * 0.37, 1.0)
		var x := sin(i * 12.9) * spread * 0.9 + sin(_age * 5.0 + i) * 4.0
		draw_arc(Vector2(x, -rise * HEIGHT * 1.2), 2.0 + rise * 5.0, 0.0, TAU, 12, Color(0.85, 1.0, 0.6, (1.0 - rise) * density), 1.5)
