class_name MagicLaser
extends Node2D
## Вспышка магического лазера: горизонтальный луч в обе стороны от лавки.
## Только визуал — скелетов убивает player.gd.

const GROW_TIME := 0.12  # за сколько луч долетает до края: меньше — быстрее
const HOLD_TIME := 0.35
const FADE_TIME := 0.4
# Слои от заднего к переднему. width — толщина, solid — какая её доля без размытия (0..1)
const LAYERS := [
	{"color": Color(0.2, 0.7, 1.0, 0.5), "width": 22, "solid": 0.15},   # широкое размытое сияние
	{"color": Color(0.35, 0.85, 1.0, 0.6), "width": 8, "solid": 0.5},  # средний
	{"color": Color(0.9, 1.0, 1.0, 1.0), "width": 2, "solid": 0.6},     # узкий, самый яркий
]

static func fire(parent: Node, pos: Vector2, radius: float) -> void:
	var laser := MagicLaser.new()
	parent.add_child(laser)
	laser.global_position = pos
	laser._play(radius)

func _play(radius: float) -> void:
	z_index = 50
	var beams := LAYERS.map(_add_beam)
	var grow := func(r: float) -> void:
		for beam: NinePatchRect in beams:
			var width := beam.size.y
			beam.size.x = 2.0 * r + width
			beam.position.x = -r - width / 2.0
	grow.call(1.0)
	var tween := create_tween()
	tween.tween_method(grow, 1.0, radius, GROW_TIME)
	tween.tween_interval(HOLD_TIME)
	tween.tween_property(self, "scale:y", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)

# Мягкий круг, растянутый за середину: края и концы луча размыты одинаково
func _add_beam(layer: Dictionary) -> NinePatchRect:
	var width: int = layer.width
	var color: Color = layer.color
	var texture := GradientTexture2D.new()
	texture.width = width
	texture.height = width
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	texture.gradient.offsets = PackedFloat32Array([layer.solid, 1.0])
	texture.gradient.colors = PackedColorArray([color, Color(color, 0.0)])
	var beam := NinePatchRect.new()
	beam.texture = texture
	beam.patch_margin_left = width / 2 - 1
	beam.patch_margin_right = width / 2 - 1
	beam.size = Vector2(width, width)
	beam.position.y = -width / 2.0
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Не зависит от освещения: ночью луч должен светиться
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	beam.material = mat
	add_child(beam)
	return beam
