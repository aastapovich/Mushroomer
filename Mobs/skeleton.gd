extends CharacterBody2D

@export var speed: int = 50
@export var gold_coin_count: int = 2   # количество монет за уничтожение
@export var shop_damage: int = 10      # Урон наносимый скелетом
@export var respawnable: bool = false  # true — статический скелет (2 шт. в сцене)

const SHOP_STOP_DIST: float = 150.0    # дистанция остановки у магазина
const RETREAT_DIST_MIN: float = 100.0  # минимальный отход
const RETREAT_DIST_MAX: float = 250.0  # максимальный отход

@onready var animation_player = $AnimationPlayer
@onready var anim_flip = $AnimatedSprite2D
@onready var flip_light: Node2D = $Light
@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox

var shop_ref = null
var alive = true
var direction: int = 1
var _retreating: bool = false

func _ready() -> void:
	speed += randi_range(-10, 10)
	shop_ref = Signals.shop
	flip_light.add_to_group("entity_lights")
	self.modulate.a = 1.0 # восстанавливаем прозрачность
	animation_player.play("RESET")
	shop_damage += randi_range(-5, 5)
	_init_direction()
	_run_cycle()

# Вычисляет начальное направление к магазину
func _init_direction() -> void:
	direction = -1 if position.x > 0 else 1
	_flip(direction)

# Флипает спрайт и свет по направлению
func _flip(d: int) -> void:
	anim_flip.flip_h = d < 0
	flip_light.scale.x = float(d)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_safeguard()

# Защита от потери ориентации и вылета за мир
func _safeguard() -> void:
	if not alive:
		return
	# 1. Вылетел за нижнюю границу мира
	if position.y < -640:
		position.y = -630.0
		return
	# 2. Идёт в неверном направлении и отдалился от магазина > 200 пикс
	if not _retreating and shop_ref:
		var correct_dir: int = -1 if global_position.x > 0 else 1
		if correct_dir != direction and abs(global_position.x) > 200.0:
			direction = correct_dir
			_flip(direction)
			velocity.x = direction * speed

# Главный цикл: идти → атаковать → отойти → развернуться → повторить
func _run_cycle() -> void:
	while alive:
		# ── 1. Идём к магазину ────────────────────────────────────────────
		velocity.x = direction * speed
		animation_player.play("Walk")
		while alive:
			if shop_ref and abs(global_position.x) <= SHOP_STOP_DIST:
				break
			await get_tree().process_frame
		if not alive:
			return

		# ── 2. Стоп → атака → урон магазину ──────────────────────────────
		velocity.x = 0.0
		animation_player.play("Atack")
		await animation_player.animation_finished
		if not alive:
			return
		if shop_ref:
			shop_ref.health -= shop_damage      # передаем в shop оставшееся количество здоровья
			shop_ref.animation_text(shop_damage) # передаем в shop, в функцию анимации текста урон нанесенный мобом
			
		# ── 3. Разворот и отход на 100–150 пикс ──────────────────────────
		_retreating = true
		direction = -direction
		_flip(direction)
		var target_x = position.x + direction * randf_range(RETREAT_DIST_MIN, RETREAT_DIST_MAX)
		velocity.x = direction * speed
		animation_player.play("Walk")
		while alive:
			var reached = (direction > 0 and position.x >= target_x) or \
						  (direction < 0 and position.x <= target_x)
			if reached:
				break
			await get_tree().process_frame
		_retreating = false
		if not alive:
			return

		# ── 4. Разворот к магазину — цикл начнётся заново ────────────────────────────────────────────────────────
		direction = -direction
		velocity.x = 0.0
		animation_player.play("Pause")
		await animation_player.animation_finished
		_flip(direction)

# Смерть скелета
func death() -> void:
	alive = false
	disable_hit_box.set_deferred("disabled", true)  # ← было: disable_hit_box.disabled = true
	velocity.x = 0.0
	animation_player.play("Death")
	await animation_player.animation_finished
	animation_player.play("smoke")
	await animation_player.animation_finished
	Gold.spawn(get_parent(), global_position, gold_coin_count)
	Signals.skeleton_killed.emit()
	if respawnable:
		_respawn()
	else:
		Global.sceleton_count -= 1
		queue_free()

# Респаун статических скелетов
func _respawn() -> void:
	await get_tree().create_timer(2.0).timeout
	alive = true
	velocity = Vector2.ZERO
	shop_ref = Signals.shop
	position.x = 900 * -direction
	disable_hit_box.disabled = false
	self_modulate.a = 1.0 # восстанавливаем прозрачность
	_init_direction()
	_run_cycle()

# HitBox скелета перекрылся с HurtBox игрока
func _on_hit_box_area_entered(_area: Area2D) -> void:
	if not alive:
		return
	var player = Signals.player
	if not player:
		print("not player")
		return
	if player.state == player.SLIDE:
		death()  # скелет умирает, урона нет
		print("slide")
	else:
		print("damage")
		player.take_damage(shop_damage)
		death()

# Герой ударил скелета (HurtBox скелета перекрылся с HitBox игрока)
func take_damage(_amount: int = 0) -> void:
	if alive:
		death()
