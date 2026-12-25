class_name Bullet
extends CharacterBody2D

@export var bullet_damage_amount: int = 60   # урон грибу (скелету — смерть)
@export var side_damage: int = 15            # урон остальных шаров веера: первый бьёт в полную силу
@export var bullet_speed: float = 400.0

const SIDE_SIZE := 0.8
const SPEEDS := [1.0, 1.28, 0.72, 1.12, 0.58, 0.88]  ## во сколько раз каждый шар веера быстрее первого: одни обгоняют, другие отстают
const GRAVITY := 980.0         ## get_gravity() в первый миг ещё ноль
const AIM_REACH := 520.0       ## до стольких точек видит летящего
const SIDE_LIGHTS := 2         ## лампы есть только у первых: шесть в одном месте — уже прожектор

var _number: int = 0           # который в броске: 0 — главный, остальные летят дугами всё выше
var _reach: float = 1.0
var _direction: int = 1
var _start_x: float
var _travel_distance: float


func _init() -> void:
	Tuning.apply(self, "ball")

func _ready() -> void:
	_travel_distance = randf_range(400.0, 500.0) * _reach
	velocity.x = _direction * bullet_speed * sqrt(_reach)  # иначе не докатится: земля тормозит
	if _number == 0:
		_aim_up.call_deferred()
		return
	bullet_damage_amount = side_damage
	velocity.x *= SPEEDS[_number % SPEEDS.size()] * randf_range(0.93, 1.07)
	velocity.y = -70.0 - 85.0 * _number
	_aim_up.call_deferred()
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # без своей лампы ночью были бы чёрными
	for part in get_children():
		if part is Node2D and part.name not in ["HitArea", "CollisionShape2D"]:
			part.scale *= SIDE_SIZE
			if part is Sprite2D:
				part.material = glow
	$PointLight2D.visible = _number < SIDE_LIGHTS
	if _number >= SIDE_LIGHTS:
		$Sprite2D.modulate = Color(1.0, 0.55, 0.15)
		$Sprite2D2.modulate = Color(0.95, 0.15, 0.05)


# Кто-то летает впереди (Баба-яга в ступе) — шар сам взмывает к нему
func _aim_up() -> void:
	for flyer in get_tree().get_nodes_in_group("flyers"):
		var way: Vector2 = flyer.global_position + Vector2(0, -80) - global_position
		if way.x * _direction < -30.0 or absf(way.x) > AIM_REACH or way.y > -90.0:
			continue
		var time := maxf(absf(way.x) / bullet_speed, 0.4) + 0.05 * _number
		velocity = Vector2(way.x / time, way.y / time - 0.5 * GRAVITY * time)
		return

func _physics_process(_delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * _delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 100.0 * _delta)  # торможение
		if abs(global_position.x - _start_x) >= _travel_distance or is_zero_approx(velocity.x):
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
## не проскочить над пауком или грибом, стоящим вплотную. number — который шар в веере
static func bullet_spawn(parent: Node, pos: Vector2, direction: int, from_y: float = 0.0,
		number: int = 0, reach: float = 1.0) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var scene: PackedScene = load("res://Player/Bullet/bullet.tscn")
	var bullet = scene.instantiate()
	bullet._direction = direction
	bullet._number = number
	bullet._reach = reach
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
		Juice.explosion(global_position, 0.6 if _number == 0 else 0.3)
		target.take_damage(bullet_damage_amount)
