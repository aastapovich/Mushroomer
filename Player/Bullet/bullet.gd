class_name Bullet
extends CharacterBody2D

@export var bullet_damage_amount: int = 60   # урон грибу (скелету — смерть)
@export var bullet_speed: float = 400.0

var _direction: int = 1
var _start_x: float
var _travel_distance: float


func _ready() -> void:
	_travel_distance = randf_range(400.0, 500.0)
	velocity.x = _direction * bullet_speed


func _physics_process(_delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * _delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 100.0 * _delta)  # торможение
		if abs(global_position.x - _start_x) >= _travel_distance:
			bullet_out()
	move_and_slide()

func _drop_from(height: float) -> void:
	var tween := create_tween().set_parallel(true)
	for part in get_children():
		if part is Node2D and part.name not in ["HitArea", "CollisionShape2D"]:
			tween.tween_property(part, "position:y", part.position.y, 0.22).from(part.position.y + height).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

func bullet_out() -> void:
	set_physics_process(false)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.4)
	tween.chain().tween_callback(queue_free)

## from_y — насколько выше вылетает рисунок шара (из корзины). Сам шар летит низко, чтобы
## не проскочить над пауком или грибом, стоящим вплотную
static func bullet_spawn(parent: Node, pos: Vector2, direction: int, from_y: float = 0.0) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var scene: PackedScene = load("res://Player/Bullet/bullet.tscn")
	var bullet = scene.instantiate()
	bullet._direction = direction
	parent.add_child(bullet)
	var spawn_pos = pos + Vector2(direction * 40.0, 0.0)
	bullet.global_position = spawn_pos
	bullet._start_x = spawn_pos.x
	bullet._drop_from(from_y)

func _on_hit_area_area_entered(area: Area2D) -> void:
	if not is_inside_tree():
		return
	var target = area.get_parent().get_parent().get_parent()
	if is_instance_valid(target) and target.has_method("take_damage"):
		Juice.explosion(global_position, 0.6)
		target.take_damage(bullet_damage_amount)
