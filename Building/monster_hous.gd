extends Area2D

@export var home_hearth: int         = 1000  # HP дерева
@export var bomb_damage_min: int     = 50    # Мин. урон супер-бомбы
@export var bomb_damage_max: int     = 80    # Макс. урон супер-бомбы
@export var bomb_period_min: float   = 5.0   # Мин. период вылета (сек)
@export var bomb_period_max: float   = 10.0  # Макс. период вылета (сек)
@export var skeleton_spawn_interval: float = 20.0
@export var skeleton_spawn_limit: int = 10


@onready var skeleton_scene: PackedScene = preload("res://Mobs/skeleton.tscn")
@onready var skeleton_timer: Timer = $SkeletonTimer
@onready var timer_bomb: Timer = $TimerBomb
@onready var animation_player: AnimationPlayer   = $AnimationPlayer
@onready var damage_text: Label                  = $DamageText
@onready var effects: Node2D                     = $Effects
@onready var effects_anim: AnimatedSprite2D      = $Effects/AnimatedSprite2D2
@onready var damage_particles: CPUParticles2D    = $Effects/Damage
# Позиции бомбы в локальных координатах MonsterHous
const BOMB_START := Vector2(55.0, -90.0)    # Труба дома

var current_health: int
var player_in_zone: bool = false

func _ready() -> void:
	timer_bomb.wait_time = bomb_period_min
	skeleton_timer.wait_time = skeleton_spawn_interval
	skeleton_timer.autostart = true
	current_health       = home_hearth
	damage_text.visible  = false
	effects.visible      = false
	_update_zone_visuals()
	spawn() # спавнит первого скелета не дожидаясь таймера



func _on_body_entered(body: Node2D) -> void:
	if body == Signals.player:
		player_in_zone = true
		_update_zone_visuals()


func _on_body_exited(body: Node2D) -> void:
	if body == Signals.player:
		player_in_zone = false
		_update_zone_visuals()


# Игрок ударил дерево
func _on_hurt_box_area_entered(area: Area2D) -> void:
	if area.owner != Signals.player:
		return
	if Signals.player:
		take_damage(Signals.player.damage_current)

func take_damage(amount: int) -> void:
	current_health -=  amount
	if player_in_zone:
		animation_player.play("damage")
		animation_player.queue("default")
		effects_anim.play("Plazma")
	damage_particles.restart()

	_update_zone_visuals()
	damage_text.text = str(current_health)

	if current_health <= 0:
		_on_destroyed()


func _launch_bomb() -> void:
	var bomb = preload("res://Building/monstr_bullet.tscn").instantiate()
	get_parent().add_child(bomb)
	# старт (труба)
	bomb.global_position = global_position + BOMB_START
	bomb.spawn()

func _update_zone_visuals() -> void:
	var show_runtime_vfx := player_in_zone and current_health < home_hearth

	if player_in_zone:
		animation_player.play("default")
	else:
		animation_player.stop()

	effects.visible = show_runtime_vfx
	damage_text.visible = show_runtime_vfx
	if show_runtime_vfx:
		effects_anim.play("default")
		timer_bomb.start()
	else:
		timer_bomb.stop()
		effects_anim.stop()
		damage_particles.emitting = false

#func _update_zone_visuals() -> void:
	#var show_runtime_vfx := player_in_zone and first_hit_done
#
	#if player_in_zone:
		#animation_player.play("default")
	#else:
		#animation_player.stop()
#
	#effects.visible = show_runtime_vfx
	#damage_text.visible = show_runtime_vfx
#
	#if show_runtime_vfx:
		#effects_anim.play("default")
	#else:
		#effects_anim.stop()
		#damage_particles.emitting = false


func _on_destroyed() -> void:
	set_process(false)
	player_in_zone = false
	_update_zone_visuals()
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 1.5)
	tween.chain().tween_callback(queue_free)


func _on_timer_bomb_timeout() -> void:
	if player_in_zone:
		_launch_bomb()

func _on_skeleton_timer_timeout() -> void:
	if Global.sceleton_count > skeleton_spawn_limit:
		return
	else :
		spawn()

func spawn() -> void:
	var sk = skeleton_scene.instantiate()
	get_parent().add_child(sk)
	sk.global_position = global_position + Vector2(55, 0)

	if sk.has_node("Light"):
		var game_root = get_tree().get_root().get_node("Game")
		if game_root:
			sk.get_node("Light").modulate.a = game_root._lights_alpha

	Global.sceleton_count += 1
	print(Global.sceleton_count)
	
