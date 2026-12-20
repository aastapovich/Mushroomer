class_name DamageNumber
extends Label
## Цифра урона: выпрыгивает из врага, подлетает дугой и тает. Чем больнее удар, тем она крупнее.

const LIFE := 0.8
const MAX_NUMBERS := 40

static var _alive: int = 0

var _speed := Vector2(randf_range(-70.0, 70.0), -300.0)
var _age: float = 0.0

static func add(stage: Node, at: Vector2, amount: int, color: Color) -> void:
	if stage == null or amount <= 0 or _alive >= MAX_NUMBERS:
		return
	var label := DamageNumber.new()
	var power := clampf(amount / 60.0, 0.0, 1.0)
	label.text = str(amount)
	if color.a == 0.0:
		color = Color(1.0, 0.97, 0.8).lerp(Color(1.0, 0.5, 0.1), power)
	label.add_theme_font_override("font", Wood.TITLE_FONT)
	label.add_theme_font_size_override("font_size", int(lerpf(30.0, 56.0, power)))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.03, 0.05))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 60
	label.scale = Vector2.ONE * 1.9
	stage.add_child(label)
	label.size = label.get_minimum_size()
	label.pivot_offset = label.size / 2.0
	label.global_position = at - label.size / 2.0 + Vector2(randf_range(-12.0, 12.0), 0.0)

func _enter_tree() -> void:
	_alive += 1

func _exit_tree() -> void:
	_alive -= 1

func _process(delta: float) -> void:
	_age += delta
	_speed.y += 620.0 * delta
	position += _speed * delta
	scale = scale.lerp(Vector2.ONE, minf(delta * 14.0, 1.0))
	modulate.a = minf((LIFE - _age) / 0.3, 1.0)
	if _age >= LIFE:
		queue_free()
