extends CharacterBody2D

signal exploded ## Снаряд завершил полет — пора включать HitBox

@export_group("Полёт")
@export var lateral_displacement: float = 150.0   ## Скорость по X (пикс/с)
@export var up_displacement: float = 700.0         ## Начальная скорость вверх (пикс/с)
@export var timer_exp: float = 8.0                 ## Время спавна бомб (max)
@export var timer_min: float = 4.0                 ## Время спавна бомб (max)

@export_group("Урон")
@export var bomb_damage_min: int     = 50    # Мин. урон супер-бомбы
@export var bomb_damage_max: int     = 80    # Макс. урон супер-бомбы

@onready var timer_explosion: Timer = $TimerExplosion
@onready var particles: CPUParticles2D = $Explosion/CPUParticles2D
@onready var particles_tail: CPUParticles2D = $ParticlesTail
@onready var sprite_on_off: Sprite2D = $Sprite2D


const MAX_SPIDERS := 12

var current_health: int
var bomb_damage: int
var spiders: int = 0  # сколько паучков разбежится после взрыва (бомбы из логова Короля)


func _ready() -> void:
	bomb_damage = bomb_damage_min
	timer_explosion.wait_time = timer_exp
	timer_explosion.autostart = true
	particles_tail.emitting = true
	sprite_on_off.visible = true
	#spawn()
	
func spawn(health) -> void:
	if health:
		timer_explosion.wait_time = timer_min
		bomb_damage = bomb_damage_max
	velocity = Vector2(-lateral_displacement, -up_displacement)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 100.0 * delta)  # торможение

	move_and_slide()

func _explode() -> void:
# tree_exited → monster_hous выключает CollisionHitBox
	sprite_on_off.visible = false
	particles_tail.emitting = false
	particles.emitting = true
	Sounds.play("Бомба_взрыв", global_position)
	_release_spiders()
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree():
		return
	exploded.emit()
	queue_free()

func _release_spiders() -> void:
	for i in spiders:
		if get_tree().get_nodes_in_group("spiders").size() >= MAX_SPIDERS:
			return
		var spider := Spider.new()
		spider.position = position + Vector2(randf_range(-20.0, 20.0), -10.0)
		spider.velocity = Vector2(randf_range(-160.0, 160.0), randf_range(-220.0, -110.0))
		get_parent().add_child(spider)

func _on_timer_explosion_timeout() -> void:
	_explode()

func _on_hit_box_area_entered(area: Area2D) -> void:
	# area = HurtBox -> DamageBox -> MonstrBullet
	var target = area.get_parent().get_parent().get_parent()
	if target.has_method("take_damage"):
		target.take_damage(bomb_damage)
