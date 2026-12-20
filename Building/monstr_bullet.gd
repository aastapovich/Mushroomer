extends CharacterBody2D
## Бомба из трубы дома монстров. Летит туда, куда её бросили, и взрывается, когда догорит фитиль.
## Круг на земле показывает, где рванёт и докуда достанет.

signal exploded ## Снаряд завершил полёт

@export var fuse: float = 2.0              ## Через сколько секунд взорвётся
@export var up_speed: float = 700.0        ## Начальная скорость вверх (пикс/с)
@export_group("Урон")
@export var blast_radius: float = 300.0    ## Докуда достаёт взрыв в обе стороны
@export var edge_damage: float = 0.35      ## Какая доля урона достаётся тому, кто на самом краю
@export var bomb_damage_min: int = 25      ## Урон в середине взрыва
@export var bomb_damage_max: int = 40      ## То же, когда дому осталось меньше половины здоровья

@onready var timer_explosion: Timer = $TimerExplosion
@onready var particles: CPUParticles2D = $Explosion/CPUParticles2D
@onready var particles_tail: CPUParticles2D = $ParticlesTail
@onready var sprite_on_off: Sprite2D = $Sprite2D
@onready var hit_box: Area2D = $HitBox      ## Зона взрыва

const MAX_SPIDERS := 12
const GREEN := Color(0.35, 1.0, 0.45)

var bomb_damage: int
var spiders: int = 0        # сколько паучков разбежится после взрыва (бомбы из логова Короля)
var harmless: bool = false  # хлопушка гибнущего дома: взрывается, но не ранит

func _ready() -> void:
	bomb_damage = bomb_damage_min
	timer_explosion.start(fuse)
	particles_tail.emitting = true
	var zone := RectangleShape2D.new()
	zone.size = Vector2(blast_radius * 2.0, 48.0)
	var shape: CollisionShape2D = $HitBox/CollisionShape2D
	shape.shape = zone
	shape.rotation = 0.0
	shape.scale = Vector2.ONE

## Бросить так, чтобы упала в точке x. angry — дом при смерти, бомба сильнее
func spawn(angry: bool, x: float) -> void:
	if angry:
		bomb_damage = bomb_damage_max
	var ground := Vector2(x, Gib.GROUND - 3.0)
	var fall: float = maxf(ground.y - 18.0 - global_position.y, 0.0)
	var gravity: float = get_gravity().y if get_gravity().y > 0.0 else 980.0
	var fly_time := (up_speed + sqrt(up_speed * up_speed + 2.0 * gravity * fall)) / gravity
	velocity = Vector2((x - global_position.x) / fly_time, -up_speed)
	Juice.ground(GroundFx.WARNING, ground, blast_radius, Juice.FIRE if angry else GREEN, fuse)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)  # почти не катится: взрыв там, где круг

	move_and_slide()

func _explode() -> void:
	sprite_on_off.visible = false
	particles_tail.emitting = false
	particles.emitting = true
	set_physics_process(false)
	Sounds.play("Бомба_взрыв", global_position)
	if harmless:
		Juice.explosion(global_position, 0.5, GREEN)
	else:
		_show_blast()
		_blast()
		_release_spiders()
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree():
		return
	exploded.emit()
	queue_free()

# Волна по земле доходит ровно дотуда, докуда достаёт урон
func _show_blast() -> void:
	var ground := Vector2(global_position.x, Gib.GROUND - 3.0)
	Juice.explosion(global_position, 1.0)
	Juice.ground(GroundFx.WAVE, ground, blast_radius, Juice.FIRE, 0.45)
	Juice.ground(GroundFx.CRACK, ground, blast_radius * 0.5, Juice.FIRE, 1.0)
	Juice.spray(ground, Spray.STONES, 16, Vector2.UP)
	Juice.spray(ground, Spray.DUST, 8, Vector2(-1.0, -0.2))
	Juice.spray(ground, Spray.DUST, 8, Vector2(1.0, -0.2))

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

# Ранит один раз, в миг взрыва, и чем дальше от середины, тем слабее. Летящая бомба не опасна
func _blast() -> void:
	for area in hit_box.get_overlapping_areas():
		# area = HurtBox -> DamageBox -> AtackDirection -> Player
		var target = area.get_parent().get_parent().get_parent()
		if target.has_method("take_damage"):
			var away := clampf(absf(target.global_position.x - global_position.x) / blast_radius, 0.0, 1.0)
			target.take_damage(roundi(bomb_damage * lerpf(1.0, edge_damage, away)), global_position.x)
