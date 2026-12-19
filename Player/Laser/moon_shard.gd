class_name MoonShard
extends Node2D
## Осколок Лунного Шара: поднимается из дерева и влетает в героя.
## Только визуал — сам дар выдаёт game.gd.

signal arrived

const RISE_TIME := 1.2
const FLY_TIME := 1.6

var target: Node2D
var _from: Vector2
var _pulse: float = 0.0

func _ready() -> void:
	z_index = 50
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	scale = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.4)
	tween.parallel().tween_property(self, "position", Vector2(0, -160), RISE_TIME) \
		.as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): _from = global_position)
	tween.tween_method(_fly, 0.0, 1.0, FLY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		arrived.emit()
		queue_free())

# Герой движется, поэтому цель пересчитывается каждый кадр
func _fly(t: float) -> void:
	if is_instance_valid(target):
		global_position = _from.lerp(target.global_position, t)

func _process(delta: float) -> void:
	_pulse += delta * 6.0
	queue_redraw()

func _draw() -> void:
	var r := 1.0 + sin(_pulse) * 0.12
	draw_circle(Vector2.ZERO, 34.0 * r, Color(0.2, 0.6, 1.0, 0.18))
	draw_circle(Vector2.ZERO, 22.0 * r, Color(0.35, 0.8, 1.0, 0.35))
	draw_circle(Vector2.ZERO, 11.0, Color(0.95, 1.0, 1.0, 1.0))
