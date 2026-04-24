extends CharacterBody2D


enum {
	MOVE,
	ATTACK,
	ATTACK1,
	ATTACK2,
	ATTACK3,
	BLOCK,
	SLIDE,
	DAMAGE,
	DEATH
}
const SPEED: float = 100.0
const JUMP_VELOCITY: float = -400.0

@export var max_health: int  = 100           ## Здоровье
@export var max_lives: int = 5               ## Максимальное количество жизней
@export var recovery_health: float = 0.2     ## Скорость восстановления здоровья 0.0 - 1.0
@export var rebound: int = 200               ## Дистанция отскока, при получении урона


@onready var anim = $AnimatedSprite2D
@onready var animation = $AnimationPlayer
@onready var flip_atack_collision = $AtackDirection
@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox
@onready var light: Node2D = $Light

var health: int		# Здоровье Героя
var alive: bool = true	# Жизнь врага
var lives: int = 3	# Количество жизней
var gold: int = 0	# Количество золота
var state: int = MOVE	# Машина состояний - движения и действия Героя
var run_speed: int = 1	# Увеличение скорости при беге Героя
var combo: bool = false	# Серия ударов при атаке
var atack_cooldown: bool = true
var freeze_atack: float = 0.5
var damage_current: int = 10
var add_health: float = 0.1
var dir

func _ready() -> void:
	Signals.player = self
	self.add_to_group("player")
	light.add_to_group("entity_lights")
	health = max_health
	disable_hit_box.disabled = true

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if health <= max_health:
		add_health += recovery_health/10 # для уменьшения скорости восстановления 
		if add_health >= 5:
			add_lives_health() # перерасчитываем жизни

	match state:
		MOVE:
			move_state()
		ATTACK:
			atack_state()
		ATTACK1:
			atack_1_state()
		ATTACK2:
			atack_2_state()
		ATTACK3:
			atack_3_state()
		BLOCK:
			block_state()
		SLIDE:
			slide_state()
		DAMAGE:
			damage_state()
		DEATH:
			death_state()
	
	if velocity.y > 0:
		animation.play("Fall")
		
	move_and_slide()

# Если здоровье перевалило за 100%, добавляем 1 жизнь
func add_lives_health():
	if health == max_health:
		if lives < max_lives:
			lives += 1
			Signals.player_died.emit(lives)
			health -= max_health
		else :
			lives = max_lives
	else:
		health += 5
		add_health = 0.0
		Signals.player_health_changed.emit(health)

func move_state():
	var direction := Input.get_axis("left", "right")
	if direction:
		dir = direction
		velocity.x = direction * SPEED * run_speed
		if velocity.y == 0:
			if run_speed == 2:
				animation.play("Run")
			else:
				animation.play("Walk")	

		anim.flip_h = direction < 0
		flip_atack_collision.rotation_degrees = 0 if direction > 0 else 180	
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		if velocity.y == 0:
			animation.play("Idle")
	if Input.is_action_pressed("run"):
		run_speed = 2
	else:
		run_speed = 1
	if Input.is_action_just_pressed("block"):
		if velocity.x == 0:
			state = BLOCK
		else:
			state = SLIDE
	if Input.is_action_just_pressed("atack") and atack_cooldown:
		state = ATTACK
	if Input.is_action_just_pressed("super_atack") and atack_cooldown:
		state = ATTACK3

func block_state():
	velocity.x = 0
	animation.play("Block")
	if Input.is_action_just_released("block"):
		state = MOVE

func slide_state():
	animation.play("Slide")
	await animation.animation_finished
	state = MOVE

func atack_state():
	damage_current = 10
	if Input.is_action_just_pressed("atack"):
		state = ATTACK1
	velocity.x = 0
	animation.play("Atack")
	await animation.animation_finished
	state = MOVE
	atack_freeze()

func atack_1_state():
	damage_current = 15
	if Input.is_action_just_pressed("atack"):
		state = ATTACK2
	animation.play("Atack1")
	await animation.animation_finished
	state = MOVE

func atack_2_state():
	damage_current = 20
	animation.play("Atack2")
	await animation.animation_finished
	state = MOVE	

func atack_3_state():
	damage_current = 50
	animation.play("Atack3")
	await animation.animation_finished
	state = MOVE	

func combo_1():
	combo = true
	await animation.animation_finished
	combo = false

func atack_freeze():
	atack_cooldown = false
	await get_tree().create_timer(freeze_atack).timeout
	atack_cooldown = true

func damage_state():
	if not alive: return
	animation.play("Damage")
	await animation.animation_finished
	if state != DAMAGE:
		return
	Signals.player_health_changed.emit(health)
	state = MOVE

func damage_animation():
	velocity.x = 0
	self.modulate = Color(1,0,0,1)
	if anim.flip_h == true:
		velocity.x += rebound
	else:
		velocity.x -= rebound
	var tween = get_tree().create_tween()
	tween.parallel().tween_property(self, "velocity", Vector2.ZERO, 0.3)
	tween.parallel().tween_property(self, "modulate", Color(1,1,1,1), 0.1)

func death_state():
	if not alive:
		return
	alive = false
	velocity.x = 0
	var tree = get_tree()
	animation.play("Death")
	await animation.animation_finished
	# Остановка игры
	tree.change_scene_to_file("res://UI/MainMenu/main.tscn")

func take_damage(enemy_damage: int) -> void:
	if not alive:
		return
	# Если игрок блокирует или скользит, уменьшаем урон
	if state == BLOCK:
		enemy_damage /= 5
	elif state == SLIDE:
		enemy_damage = 0
		return

	# Устанавливаем состояние урона
	state = DAMAGE
	damage_animation()
	# Вычисляем оставшийся урон после вычитания из текущего здоровья
	var remaining_damage = enemy_damage - health
	# Если урон больше текущего здоровья
	if remaining_damage > 0:
		# Если остались жизни, восстанавливаем здоровье до максимума
		if lives > 0:
			lives -= 1 # Уменьшаем количество жизней
			health = max_health
			health -= remaining_damage
			Signals.player_died.emit(lives)
			alive = true
			state = MOVE
		else:
			# Если жизней не осталось, устанавливаем здоровье в 0
			health = 0
			state = DEATH
	else:
		# Если урона хватает для текущего здоровья
		health -= enemy_damage
	# Отправляем сигнал о количестве здоровья
	Signals.player_health_changed.emit(health)

func bullet_damage() -> void:
	var bullet_dir := -1 if anim.flip_h else 1
	Bullet.bullet_spawn(get_parent(), global_position, bullet_dir)

func _on_hit_box_area_entered(area: Area2D) -> void:
	# area = Enemy HurtBox -> DamageBox -> AtackDirection -> Mushroom
	var target = area.get_parent().get_parent().get_parent()
	if target.has_method("take_damage"):
		target.take_damage(damage_current)
