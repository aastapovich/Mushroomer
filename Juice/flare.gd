class_name Flare
extends Node2D
## Мгновенный светящийся след удара: звезда, росчерк клинка или ударная волна.

enum {STAR, SLASH, RING}

const TIME := {STAR: 0.12, SLASH: 0.16, RING: 0.32}

var _shape: int
var _size: float
var _color: Color
var _age: float = 0.0

static func add(stage: Node, at: Vector2, shape: int, size: float, color: Color, angle: float = NAN) -> void:
	if stage == null or size < 1.0:
		return
	var flare := Flare.new()
	flare._shape = shape
	flare._size = size
	flare._color = color
	flare.rotation = randf_range(0.0, PI) if is_nan(angle) else angle
	flare.z_index = 13
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	flare.material = glow
	stage.add_child(flare)
	flare.global_position = at

func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME[_shape]:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var t := clampf(_age / TIME[_shape], 0.0, 1.0)
	var fade := 1.0 - t
	match _shape:
		STAR:
			var r := _size * (0.6 + 0.4 * t)
			for i in 4:
				_blade(i * PI / 4.0, r * (1.0 if i % 2 == 0 else 0.55), r * 0.13 * fade, _color)
			draw_circle(Vector2.ZERO, _size * 0.22 * fade, Color.WHITE)
		SLASH:
			_blade(0.0, _size * (0.5 + 0.5 * sqrt(t)), _size * 0.075 * fade, _color)
		RING:
			var r := _size * (1.0 - fade * fade * fade)
			draw_arc(Vector2.ZERO, maxf(r, 1.0), 0.0, TAU, 40, Color(_color, fade * 0.8), maxf(_size * 0.13 * fade, 1.0), true)

# Длинный ромб, острый с обоих концов
func _blade(angle: float, length: float, width: float, color: Color) -> void:
	if width < 0.2:
		return
	var along := Vector2.from_angle(angle)
	var across := along.orthogonal() * width
	draw_colored_polygon(PackedVector2Array([along * length, across, -along * length, -across]), color)
