class_name RoundSparks
extends Node2D
## Что слетает с палки в круговом ударе: звёздочки, светящиеся шарики и искры — туда, куда она летела,
## и пыль с земли. Живут чуть дольше самого круга.

enum {STAR, DOT, SPARK, DUST}

const COLORS := {
	STAR: [Color(1.0, 1.0, 1.0), Color(0.82, 0.93, 1.0), Color(1.0, 0.9, 0.55)],
	DOT: [Color(0.9, 0.97, 1.0, 0.9), Color(0.6, 0.85, 1.0, 0.85), Color(1.0, 0.92, 0.65, 0.85)],
	SPARK: [Color(1.0, 1.0, 1.0), Color(0.75, 0.9, 1.0)],
	DUST: [Color(0.78, 0.76, 0.68, 0.3), Color(0.6, 0.62, 0.62, 0.28)],
}
const SIZES := {STAR: Vector2(8.0, 17.0), DOT: Vector2(2.0, 4.5), SPARK: Vector2(1.4, 2.6), DUST: Vector2(16.0, 34.0)}
const LIVES := {STAR: Vector2(0.35, 0.7), DOT: Vector2(0.35, 0.75), SPARK: Vector2(0.15, 0.32), DUST: Vector2(0.4, 0.8)}
const FALL := {STAR: 160.0, DOT: 220.0, SPARK: 300.0, DUST: -35.0}
const DRAG := {STAR: 3.2, DOT: 2.8, SPARK: 2.0, DUST: 3.4}

static var _puff: GradientTexture2D   # мягкое пятно: у пыли и сияния нет края

var spent: bool = false        # палка остановилась, новых не будет
var _items: Array = []         # [вид, место, скорость, размер, возраст, жизнь, цвет, поворот]

func _init() -> void:
	z_index = 13
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if _puff:
		return
	_puff = GradientTexture2D.new()
	_puff.width = 64
	_puff.height = 64
	_puff.fill = GradientTexture2D.FILL_RADIAL
	_puff.fill_from = Vector2(0.5, 0.5)
	_puff.fill_to = Vector2(1.0, 0.5)
	_puff.gradient = Gradient.new()
	_puff.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_puff.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])

## Палка прошла здесь (в точках мира) и летела в сторону way
func shed(at: Vector2, way: Vector2, out: Vector2) -> void:
	_add(STAR if randf() < 0.4 else DOT, at, way * randf_range(110.0, 360.0) + out * randf_range(70.0, 300.0) + Vector2(0, randf_range(-190.0, 0.0)))
	if randf() < 0.55:
		_add(SPARK, at, way * randf_range(320.0, 620.0) + out * randf_range(60.0, 220.0))

func dust(at: Vector2, out: Vector2) -> void:
	_add(DUST, at, out * randf_range(50.0, 170.0) + Vector2(0, randf_range(-60.0, -5.0)))

func _add(kind: int, at: Vector2, speed: Vector2) -> void:
	_items.append([kind, at, speed, randf_range(SIZES[kind].x, SIZES[kind].y), 0.0, randf_range(LIVES[kind].x, LIVES[kind].y),
		COLORS[kind].pick_random(), randf() * PI])

func _process(delta: float) -> void:
	for item in _items:
		item[4] += delta
		var speed: Vector2 = item[2] * maxf(1.0 - DRAG[item[0]] * delta, 0.0)
		speed.y += FALL[item[0]] * delta
		item[2] = speed
		item[1] += speed * delta
	_items = _items.filter(func(item): return item[4] < item[5])
	if spent and _items.is_empty():
		queue_free()
	queue_redraw()

func _blur(at: Vector2, size: float, color: Color) -> void:
	draw_texture_rect(_puff, Rect2(at - Vector2.ONE * size, Vector2.ONE * size * 2.0), false, color)

func _draw() -> void:
	for item in _items:
		var age: float = item[4] / item[5]
		var place: Vector2 = item[1]
		var size: float = item[3]
		var color := Color(item[6], item[6].a * minf((1.0 - age) * 2.2, 1.0))
		match item[0]:
			DUST:
				_blur(place, size * (0.6 + 0.8 * age), color)
			DOT:
				_blur(place, size * 3.4, Color(color, color.a * 0.6))
				draw_circle(place, size * (1.0 - 0.5 * age), color)
			SPARK:
				draw_line(place, place - item[2] * 0.03, color, size)
			STAR:
				var twinkle := size * (1.0 - age * 0.6) * (0.8 + 0.2 * sin(age * 22.0 + item[7] * 5.0))
				_blur(place, twinkle * 1.1, Color(color, color.a * 0.55))
				for turn in 2:
					var along := Vector2.from_angle(item[7] * 0.3 + turn * PI / 2.0 + age) * twinkle
					var across := along.orthogonal() * 0.17
					draw_colored_polygon(PackedVector2Array([along, across, -along, -across]), color)
