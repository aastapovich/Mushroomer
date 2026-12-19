class_name MagicLaser
extends Node2D
## Вспышка магического лазера: горизонтальный луч в обе стороны от лавки.
## Только визуал — скелетов убивает player.gd.

const GROW_TIME := 0.15
const HOLD_TIME := 0.35
const FADE_TIME := 0.4

static func fire(parent: Node, pos: Vector2, radius: float) -> void:
	var laser := MagicLaser.new()
	parent.add_child(laser)
	laser.global_position = pos
	laser._play(radius)

func _play(radius: float) -> void:
	z_index = 50
	var glow := _add_beam(Color(0.2, 0.7, 1.0, 0.5), 46.0)
	var core := _add_beam(Color(0.9, 1.0, 1.0, 1.0), 12.0)
	var tween := create_tween()
	tween.tween_method(func(r: float):
		for beam in [glow, core]:
			beam.points = PackedVector2Array([Vector2(-r, 0.0), Vector2(r, 0.0)]),
		1.0, radius, GROW_TIME)
	tween.tween_interval(HOLD_TIME)
	tween.tween_property(glow, "width", 0.0, FADE_TIME)
	tween.parallel().tween_property(core, "width", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)

func _add_beam(color: Color, beam_width: float) -> Line2D:
	var beam := Line2D.new()
	beam.default_color = color
	beam.width = beam_width
	beam.begin_cap_mode = Line2D.LINE_CAP_ROUND
	beam.end_cap_mode = Line2D.LINE_CAP_ROUND
	# Не зависит от освещения: ночью луч должен светиться
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	beam.material = mat
	add_child(beam)
	return beam
