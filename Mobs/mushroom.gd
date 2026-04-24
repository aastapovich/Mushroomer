extends CharacterBody2D

@export var speed: float = 80.0          ## Скорость Моба
@export var damage: int = 20             ## Наносимый урон
@export var patrol_range: float = 450.0  ## Патрулируемая бласть
@export var recover_time: float = 0.3    ## Время следующей атаки
@export var pause_respawn: float = 2.0    ## Пауза перед респавном Моба
@export var gold_coin_count: int = 5     ## Количество выпадающих монет
@export var diamond_coin_count: int = 1  ## Количество выпадающих алмазов
@export var respavn_mob: bool = false    ## Место спауна Моба

@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var flip_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var flip_point: Node2D = $AtackDirection
@onready var flip_light: Node2D = $Light

enum State { DUTY, PATROL_TURN, RETURN, CHASE, ATTACK, RECOVER, DAMAGE, DEATH }

var state := State.DUTY:
	set(value):
		state = value
		_on_enter_state(state)

var patrol_origin: float
var home_origin: float
var patrol_dir: int = 1
var player_on_collision: bool = false
var player_on_atack: bool = false
var spavn_position_x: float = 750.0
var spavn_position_y: float = 625.0

func _ready() -> void:
	home_origin = position.x
	patrol_origin = position.x
	flip_light.add_to_group("entity_lights")
	state = State.DUTY
	disable_hit_box.set_deferred("disabled", true)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	match state:
		State.DUTY:
			if position.x >= patrol_origin + patrol_range * 0.5 and patrol_dir > 0:
				patrol_dir = -1
				state = State.PATROL_TURN
			elif position.x <= patrol_origin - patrol_range * 0.5 and patrol_dir < 0:
				patrol_dir = 1
				state = State.PATROL_TURN
			else:
				_apply_dir(patrol_dir)
				velocity.x = patrol_dir * speed
				animation.play("Run")
		State.RETURN:
			var dir: float = sign(home_origin - position.x)
			if abs(position.x - home_origin) < 8.0:
				patrol_origin = home_origin
				state = State.DUTY
			else:
				_apply_dir(dir)
				velocity.x = dir * speed
		State.CHASE:
			var dir := _dir_to_player()
			_apply_dir(dir)
			velocity.x = dir * speed
		_:
			velocity.x = 0.0

	move_and_slide()


# Возвращает -1 / 0 / 1 по X до Героя
func _dir_to_player() -> float:
	if not Signals.player:
		return 0.0
	return sign(Signals.player.position.x - position.x)


# Применяет флип спрайта, поворот AtackDirection и зеркало света
func _apply_dir(dir: float) -> void:
	_flip(dir)
	flip_point.rotation_degrees = 0 if dir > 0 else 180

# Флипает спрайт и свет по направлению
func _flip(d: float) -> void:
	flip_sprite.flip_h = d < 0
	flip_light.scale.x = sign(d) if d != 0 else flip_light.scale.x


# ─── Вход в состояния ────────────────────────────────────────────────────────

func _on_enter_state(s: State) -> void:
	match s:
		State.DUTY:        _enter_duty()
		State.PATROL_TURN: _enter_patrol_turn()
		State.RETURN:      _enter_return()
		State.CHASE:       _enter_chase()
		State.ATTACK:       _enter_atack()
		State.RECOVER:     _enter_recover()
		State.DAMAGE:      _enter_damage()
		State.DEATH:       _enter_death()


func _enter_duty() -> void:
	animation.play("Run")


func _enter_patrol_turn() -> void:
	animation.play("Idle")
	await get_tree().create_timer(2.0).timeout
	if state != State.PATROL_TURN:
		return
	state = State.DUTY


func _enter_return() -> void:
	_apply_dir(sign(home_origin - position.x))
	animation.play("Run")


func _enter_chase() -> void:
	_apply_dir(_dir_to_player())
	animation.play("Run")


func _enter_atack() -> void:
	_apply_dir(_dir_to_player())
	animation.play("Atack")
	await animation.animation_finished
	if state != State.ATTACK:
		return
	state = State.RECOVER


func _enter_recover() -> void:
	animation.stop()   # reset=true по умолчанию — сбрасывает все ключи
	animation.play("Idle")
	await get_tree().create_timer(recover_time).timeout
	if state != State.RECOVER:
		return
	if player_on_atack:
		state = State.ATTACK
	elif player_on_collision:
		state = State.CHASE
	else:
		state = State.DUTY


func _enter_damage() -> void:
	animation.play("Damage")
	await animation.animation_finished
	if state != State.DAMAGE:
		return
	if player_on_atack:
		state = State.ATTACK
	elif player_on_collision:
		state = State.CHASE
	else:
		state = State.DUTY


func _enter_death() -> void:
	disable_hit_box.set_deferred("disabled", true)
	animation.play("Death")
	await animation.animation_finished
	Gold.spawn(get_parent(), global_position, gold_coin_count, 280.0, 480.0)
	Diamond.spawn(get_parent(), global_position, diamond_coin_count, 120.0, 580.0)
	Signals.mushroom_killed.emit()
	await get_tree().create_timer(pause_respawn).timeout
	_respawn()


func _respawn() -> void:
	self.modulate.a = 1.0 # восстанавливаем прозрачность после death
	var side = 1 if respavn_mob else -1
	position = Vector2(spavn_position_x * side, spavn_position_y)
	velocity = Vector2.ZERO
	home_origin = position.x
	patrol_origin = position.x
	$Mob_health.reset()
	state = State.DUTY
	
	_spawn_effect()


func _spawn_effect() -> void:
	flip_sprite.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(flip_sprite, "modulate:a", 1.0, 1.0)

# ─── Урон / Смерть ───────────────────────────────────────────────────────────

func take_damage(amount: int) -> void:
	$Mob_health.take_damage(amount)

func _on_hit_box_area_entered(area: Area2D) -> void:
	# area = Enemy HurtBox -> DamageBox -> AtackDirection -> Player
	var target = area.get_parent().get_parent().get_parent()
	if target.has_method("take_damage"):
		target.take_damage(damage)

	#var target = area.owner
	#if target and target.has_method("take_damage"):
		#target.take_damage(damage)


func _on_mob_health_damage_received() -> void:
	if state != State.DEATH:
		state = State.DAMAGE


func _on_mob_health_no_health() -> void:
	if state != State.DEATH:
		state = State.DEATH

# ─── Зоны коллизий ───────────────────────────────────────────────────────────

func _on_atack_body_entered(_body: Node2D) -> void:
	player_on_atack = true
	if state in [State.CHASE, State.DUTY, State.PATROL_TURN, State.RETURN]:
		state = State.ATTACK


func _on_atack_body_exited(_body: Node2D) -> void:
	player_on_atack = false
	if state in [State.ATTACK, State.RECOVER]:
		state = State.CHASE


func _on_chase_body_entered(_body: Node2D) -> void:
	player_on_collision = true
	if state in [State.DUTY, State.PATROL_TURN, State.RETURN]:
		state = State.CHASE


func _on_chase_body_exited(_body: Node2D) -> void:
	player_on_collision = false
	player_on_atack = false
	if state not in [State.DAMAGE, State.DEATH]:
		state = State.RETURN
