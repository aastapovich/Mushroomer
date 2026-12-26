class_name Spider
extends CharacterBody2D
## Паучок из-под чихнувшего Короля: бежит к герою, кусает (damage) и погибает.
## Паучки из павшего Короля (raider) бегут не к герою, а грызть лавку.
## Любой удар героя его убивает. Рисуется и собирается кодом, без картинок.

signal died

const BITE_DISTANCE := Vector2(16, 40)
const LIFETIME := 10.0
const FALL_LIMIT_Y := 900.0
const GROW_TIME := 0.3        # вылетает крошечным и вырастает на лету
const SHOP_BITE := 3          # сколько здоровья лавки отгрызает за раз
const SHOP_BITES := 10        # после стольких укусов выдыхается

var damage: int = 2           # укус героя; меняется в админской панели (spider.damage)
var alive: bool = true
var raider: bool = false
var _speed: float = randf_range(110.0, 160.0)
var _age: float = 0.0
var _grown: float = 0.0
var _run: float = randf() * TAU
var _side: float = 1.0
var _wall: float = randf_range(122.0, 162.0)  # где у лавки встанет: не все в одной точке
var _bites: int = SHOP_BITES
var _bite_left: float = 0.5
var _rustle_left: float = randf_range(0.0, 0.5)  # до следующего шороха

func _init() -> void:
	Tuning.apply(self, "spider")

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
		eye.scale = Vector2.ZERO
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
		if raider:
			_raid(delta)
		else:
			_chase()
		_rustle(delta)
	_run += absf(velocity.x) * delta * 0.25
	move_and_slide()
	if alive and ((_age > LIFETIME and not raider) or position.y > FALL_LIMIT_Y):
		die()

func _process(_delta: float) -> void:
	queue_redraw()  # не в физике: там при тормозах он рисовался бы по нескольку раз за кадр
	_grown = minf(_age / GROW_TIME, 1.0)
	for child in get_children():
		if child is Polygon2D and child.scale.x < 1.0:
			child.scale = Vector2.ONE * _grown

func _chase() -> void:
	var hero = Signals.player
	if not is_instance_valid(hero) or not hero.alive:
		velocity.x = 0.0
		return
	if not _bite_hero(hero):
		_run_to(hero.global_position.x)

# К лавке, а герой на пути — укусит и его
func _raid(delta: float) -> void:
	var hero = Signals.player
	if is_instance_valid(hero) and hero.alive and _bite_hero(hero):
		return
	var shop_x: float = Signals.shop.global_position.x
	if absf(shop_x - global_position.x) > _wall:
		_run_to(shop_x)
		return
	velocity.x = 0.0
	_bite_left -= delta
	if _bite_left <= 0.0:
		_bite_left = randf_range(0.9, 1.4)
		_bites -= 1
		Signals.shop.nibble(SHOP_BITE, global_position.x)
		if _bites == 0:
			die()

func _bite_hero(hero: Node2D) -> bool:
	var to_hero := hero.global_position - global_position
	if absf(to_hero.x) > BITE_DISTANCE.x or absf(to_hero.y) > BITE_DISTANCE.y:
		return false
	Sounds.play("Паук_укус", global_position)
	hero.take_sting(damage)
	die()
	return true

func _run_to(x: float) -> void:
	_side = 1.0 if x >= global_position.x else -1.0
	velocity.x = _side * _speed
	for child in get_children():
		if child is Polygon2D:
			child.position.x = absf(child.position.x) * _side

func _rustle(delta: float) -> void:
	_rustle_left -= delta
	if _rustle_left <= 0.0:
		_rustle_left = randf_range(0.7, 1.5)
		Sounds.play("Паук_шорох", global_position, 0.15)

func take_damage(_amount: int) -> void:
	if alive:
		Sounds.play("Паук_гибель", global_position)
		Juice.spray(global_position, Spray.GOO, 12, Vector2.UP)
	die()

func die() -> void:
	if not alive:
		return
	alive = false
	died.emit()
	remove_from_group("spiders")
	velocity = Vector2(0.0, -90.0)
	var tween := create_tween()
	tween.tween_property(self, "rotation", PI, 0.25)  # кверху лапками
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var ink := Color(0.04, 0.05, 0.06)
	var side := _side
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * maxf(_grown, 0.05))
	# Все ножки одним вызовом и без сглаживания: со сглаживанием 20 паучков съедали 150 мс на кадр
	var legs := PackedVector2Array()
	for i in 4:
		var swing := sin(_run + i * PI / 2.0) * 2.5
		for dir in [-1.0, 1.0]:
			var knee := Vector2(dir * (6.0 + i * 1.3), -8.0 + i * 1.2)
			var foot := Vector2(dir * (9.0 + i * 2.2) + swing * dir, 6.0)
			legs.append_array([Vector2(dir * 2.0, -2.0), knee, knee, foot])
	draw_multiline(legs, ink, 1.6)
	draw_circle(Vector2(-4.0 * side, -3.5), 6.0, ink)
	draw_circle(Vector2(-4.5 * side, -4.5), 3.2, Color(0.22, 0.3, 0.2))
	draw_circle(Vector2(4.0 * side, -2.0), 4.0, ink)
