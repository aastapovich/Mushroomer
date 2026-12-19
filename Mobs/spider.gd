class_name Spider
extends CharacterBody2D
## Паучок из-под чихнувшего Короля: бежит к герою, кусает на 1 и погибает.
## Любой удар героя его убивает. Рисуется и собирается кодом, без картинок.

const DAMAGE := 1
const BITE_DISTANCE := Vector2(16, 40)
const LIFETIME := 10.0
const FALL_LIMIT_Y := 900.0

var alive: bool = true
var _speed: float = randf_range(110.0, 160.0)
var _age: float = 0.0
var _run: float = randf() * TAU
var _rustle_left: float = randf_range(0.0, 0.5)  # до следующего шороха

func _ready() -> void:
	add_to_group("spiders")
	z_index = 11  # поверх травы переднего плана (у неё 10), иначе паучков не видно
	collision_layer = 0
	collision_mask = 1
	var body := CollisionShape2D.new()
	body.shape = CircleShape2D.new()
	body.shape.radius = 6.0
	add_child(body)
	_build_hurt_box()
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for x in [4.0, 7.0]:
		var eye := Polygon2D.new()
		eye.polygon = PackedVector2Array([Vector2(-1.2, 0), Vector2(0, -1.4), Vector2(1.2, 0), Vector2(0, 1.4)])
		eye.position = Vector2(x, -2.5)
		eye.color = Color(1.0, 0.3, 0.15)
		eye.material = glow
		add_child(eye)

# Меч и шар ищут цель тремя уровнями выше HurtBox — повторяем это устройство
func _build_hurt_box() -> void:
	var attack := Node2D.new()
	var damage_box := Node2D.new()
	var hurt := Area2D.new()
	hurt.collision_layer = 64
	hurt.collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = 12.0
	shape.position = Vector2(0, -5)
	hurt.add_child(shape)
	damage_box.add_child(hurt)
	attack.add_child(damage_box)
	add_child(attack)

func _physics_process(delta: float) -> void:
	_age += delta
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif alive:
		_chase()
		_rustle(delta)
	_run += absf(velocity.x) * delta * 0.25
	move_and_slide()
	queue_redraw()
	if alive and (_age > LIFETIME or position.y > FALL_LIMIT_Y):
		die()

func _chase() -> void:
	var hero = Signals.player
	if not is_instance_valid(hero) or not hero.alive:
		velocity.x = 0.0
		return
	var to_hero: Vector2 = hero.global_position - global_position
	if absf(to_hero.x) <= BITE_DISTANCE.x and absf(to_hero.y) <= BITE_DISTANCE.y:
		Sounds.play("Паук_укус", global_position)
		hero.take_sting(DAMAGE)
		die()
		return
	velocity.x = signf(to_hero.x) * _speed
	for child in get_children():
		if child is Polygon2D:
			child.position.x = absf(child.position.x) * signf(velocity.x)

func _rustle(delta: float) -> void:
	_rustle_left -= delta
	if _rustle_left <= 0.0:
		_rustle_left = randf_range(0.7, 1.5)
		Sounds.play("Паук_шорох", global_position, 0.15)

func take_damage(_amount: int) -> void:
	if alive:
		Sounds.play("Паук_гибель", global_position)
	die()

func die() -> void:
	if not alive:
		return
	alive = false
	remove_from_group("spiders")
	velocity = Vector2(0.0, -90.0)
	var tween := create_tween()
	tween.tween_property(self, "rotation", PI, 0.25)  # кверху лапками
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var ink := Color(0.04, 0.05, 0.06)
	var side := 1.0 if velocity.x >= 0.0 else -1.0
	for i in 4:
		var swing := sin(_run + i * PI / 2.0) * 2.5
		for dir in [-1.0, 1.0]:
			var knee := Vector2(dir * (6.0 + i * 1.3), -8.0 + i * 1.2)
			var foot := Vector2(dir * (9.0 + i * 2.2) + swing * dir, 6.0)
			draw_polyline(PackedVector2Array([Vector2(dir * 2.0, -2.0), knee, foot]), ink, 1.6, true)
	draw_circle(Vector2(-4.0 * side, -3.5), 6.0, ink)
	draw_circle(Vector2(-4.5 * side, -4.5), 3.2, Color(0.22, 0.3, 0.2))
	draw_circle(Vector2(4.0 * side, -2.0), 4.0, ink)
