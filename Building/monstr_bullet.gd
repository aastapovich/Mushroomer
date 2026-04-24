extends CharacterBody2D

signal exploded ## Снаряд завершил полет — пора включать HitBox

@export_group("Полёт")
@export var lateral_displacement: float = -150.0   ## Скорость по X (пикс/с)
@export var up_displacement: float = 700.0        ## Начальная скорость вверх (пикс/с)
@export var timer_exp: float = 1.5  ## Время (сек) пока HitBox активен перед удалением

@export_group("Урон")
@export var bomb_damage_min: int     = 50    # Мин. урон супер-бомбы
@export var bomb_damage_max: int     = 80    # Макс. урон супер-бомбы

@onready var timer_explosion: Timer = $TimerExplosion
@onready var particles: CPUParticles2D = $Explosion/CPUParticles2D
@onready var particles_tail: CPUParticles2D = $ParticlesTail
@onready var sprite_on_off: Sprite2D = $Sprite2D


func _ready() -> void:
	timer_explosion.wait_time = timer_exp
	timer_explosion.autostart = true
	particles_tail.emitting = true
	sprite_on_off.visible = true
	#spawn()
	
func spawn() -> void:
	velocity = Vector2(lateral_displacement, -up_displacement)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	else:
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)  # торможение

	move_and_slide()



func _explode() -> void:
# tree_exited → monster_hous выключает CollisionHitBox
	sprite_on_off.visible = false
	particles_tail.emitting = false
	particles.emitting = true
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree():
		return
	exploded.emit()
	queue_free()

func _on_timer_explosion_timeout() -> void:
	_explode()

func _on_hit_box_area_entered(area: Area2D) -> void:
	# area = HurtBox -> DamageBox -> MonstrBullet
	var target = area.get_parent().get_parent().get_parent()
	if target.has_method("take_damage"):
		target.take_damage(bomb_damage_min)
