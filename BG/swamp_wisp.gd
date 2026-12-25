class_name SwampWisp
extends Node2D
## Болотный огонёк: плавает над водой, мерцает, от героя отлетает. Днём гаснет.

const GLOW := Color(0.28, 0.82, 0.74)
const CORE := Color(0.9, 1.0, 0.94)
const SHY := 170.0             # ближе герой его спугивает
const WATER := 578.0           # вода под огоньком: он отражается прямо под собой
const BANK := 648.0            # отсюда уже тропа

var _home: Vector2
var _time: float = randf() * 100.0
var _pace: float = randf_range(0.7, 1.3)
var _shift := Vector2.ZERO
var _size: float = randf_range(0.6, 1.1)
var _below := Sprite2D.new()   # отражение

func _ready() -> void:
	_home = position
	z_index = -5                       # над водой, позади героя
	add_to_group("entity_lights")      # game.gd гасит утром и зажигает вечером
	var light := CanvasItemMaterial.new()
	light.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light
	var glow := Sprite2D.new()
	glow.texture = _texture()
	glow.use_parent_material = true
	glow.scale = Vector2.ONE * _size
	add_child(glow)
	_below.texture = _texture()
	_below.use_parent_material = true
	add_child(_below)

func _process(delta: float) -> void:
	_time += delta * _pace
	var hero: Node2D = Signals.player
	var away := Vector2.ZERO
	if is_instance_valid(hero):
		var gap := global_position - hero.global_position
		if gap.length() < SHY:
			away = Vector2(signf(gap.x) * 90.0, -70.0)
	_shift = _shift.lerp(away, 1.0 - exp(-delta * 2.0))
	position = _home + _shift + Vector2(sin(_time * 0.5) * 40.0 + sin(_time * 1.3) * 9.0, sin(_time * 0.9) * 13.0)
	scale = Vector2.ONE * (1.0 + 0.12 * sin(_time * 5.0) + 0.06 * sin(_time * 11.0))
	var y := 2.0 * WATER - position.y
	_below.global_position = Vector2(position.x + sin(_time * 3.1) * 1.5, y)
	_below.scale = Vector2(0.62 + 0.08 * sin(_time * 4.0), 0.95) * _size   # рябь вытягивает свет
	_below.modulate.a = 0.4 * clampf((BANK - y) / 24.0, 0.0, 1.0)

static var _shared: GradientTexture2D
static func _texture() -> GradientTexture2D:
	if _shared:
		return _shared
	_shared = GradientTexture2D.new()
	_shared.gradient = Gradient.new()
	_shared.gradient.offsets = PackedFloat32Array([0.0, 0.1, 0.2, 0.5, 1.0])
	_shared.gradient.colors = PackedColorArray([CORE, CORE, Color(GLOW, 0.55), Color(GLOW, 0.14), Color(GLOW, 0.0)])
	_shared.width = 96
	_shared.height = 96
	_shared.fill = GradientTexture2D.FILL_RADIAL
	_shared.fill_from = Vector2(0.5, 0.5)
	_shared.fill_to = Vector2(1.0, 0.5)
	return _shared
