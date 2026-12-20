class_name Gib
extends Node2D
## Оторванная часть куклы: летит, кувыркается, скачет по земле и тает.

const GROUND := 650.0         # уровень земли
const GRAVITY := 1150.0
const MAX_GIBS := 150         # лазер по толпе: лишние части просто не летят

static var _alive: int = 0

var _speed: Vector2
var _spin: float
var _age: float = 0.0
var _life: float = randf_range(1.3, 2.2)

static func throw(stage: Node, part: Sprite2D, speed: Vector2, tint: Color) -> void:
	if stage == null or _alive >= MAX_GIBS or not part.is_inside_tree():
		return
	var gib := Gib.new()
	gib._speed = speed
	gib._spin = randf_range(-16.0, 16.0)
	gib.modulate = tint
	gib.z_index = 11
	stage.add_child(gib)
	# Крутится вокруг середины картинки, а не вокруг сустава
	gib.global_position = part.global_transform * part.get_rect().get_center()
	var copy: Sprite2D = part.duplicate()
	gib.add_child(copy)
	copy.visible = true
	copy.transform = gib.global_transform.affine_inverse() * part.global_transform

func _enter_tree() -> void:
	_alive += 1

func _exit_tree() -> void:
	_alive -= 1

func _process(delta: float) -> void:
	_age += delta
	_speed.y += GRAVITY * delta
	position += _speed * delta
	rotation += _spin * delta
	if global_position.y > GROUND - 5.0 and _speed.y > 0.0:
		global_position.y = GROUND - 5.0
		_speed = Vector2(_speed.x * 0.6, -_speed.y * 0.42 if _speed.y > 90.0 else 0.0)
		_spin *= 0.55
	modulate.a = minf((_life - _age) / 0.4, 1.0)
	if _age >= _life:
		queue_free()
