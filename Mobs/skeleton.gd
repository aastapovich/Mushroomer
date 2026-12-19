extends CharacterBody2D

signal died  # этот скелет убит (нужно ночной осаде для подсчёта волны)

@export var speed: int = 50
@export var gold_coin_count: int = 2   # количество монет за уничтожение
@export var shop_damage: int = 10      # Урон наносимый скелетом
@export var respawnable: bool = false  # true — статический скелет (2 шт. в сцене)
@export var max_health: int = 30
@export_range(0.0, 1.0, 0.01) var heart_chance: float = 0.04  # шанс уронить сердечко
@export_range(0.0, 1.0, 0.01) var magnet_chance: float = 0.03  # шанс уронить магнит

const SHOP_STOP_DIST: float = 150.0    # дистанция остановки у магазина
const RETREAT_DIST_MIN: float = 100.0  # минимальный отход
const RETREAT_DIST_MAX: float = 250.0  # максимальный отход
const RESPAWN_CLEARANCE: float = 250.0  # ближе к герою постоянный скелет не возрождается
const FALL_LIMIT_Y: float = 900.0      # ниже этой точки скелет считается провалившимся (пол ~ 650)
const FLOOR_Y: float = 610.0           # высота, на которую его возвращаем

@onready var animation_player = $AnimationPlayer
@onready var anim_flip = $AnimatedSprite2D
@onready var flip_light: Node2D = $Light
@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox


var shop_ref = null
var alive = true
var health: int
var direction: int = 1
var _retreating: bool = false
var _home_x: float  # исходная x-позиция, запоминается при старте
var _base_shop_damage: int

func _ready() -> void:
	speed += randi_range(-10, 10)
	_base_shop_damage = shop_damage
	_apply_difficulty()
	shop_ref = Signals.shop
	flip_light.add_to_group("entity_lights")
	add_to_group("skeletons")  # цели магического лазера
	self.modulate.a = 1.0 # восстанавливаем прозрачность
	animation_player.play("RESET")
	_home_x = position.x
	StepSounds.add(self, $AnimatedSprite2D/Rig, func(): return "Шаг_скелет")
	_init_direction()
	_run_cycle()

# В первые дни скелеты слабее, потом крепнут (см. game.gd, «Сложность»)
func _apply_difficulty() -> void:
	health = roundi(max_health * Global.difficulty)
	shop_damage = maxi(roundi((_base_shop_damage + randi_range(-5, 5)) * Global.difficulty), 1)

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
	# 1. Провалился за нижнюю границу мира (ось Y направлена вниз)
	if position.y > FALL_LIMIT_Y:
		position.y = FLOOR_Y
		velocity.y = 0.0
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
		while alive and is_inside_tree():
			if shop_ref and abs(global_position.x) <= SHOP_STOP_DIST:
				break
			await get_tree().process_frame
		if not alive or not is_inside_tree():
			return

		# ── 2. Стоп → атака → урон магазину ──────────────────────────────
		velocity.x = 0.0
		animation_player.play("Atack")
		await animation_player.animation_finished
		if not alive:
			return
		if shop_ref:
			Sounds.play("Удар_по_лавке", shop_ref.global_position)
			shop_ref.health -= shop_damage      # передаем в shop оставшееся количество здоровья
			shop_ref.animation_text(shop_damage) # передаем в shop, в функцию анимации текста урон нанесенный мобом
			
		# ── 3. Разворот и отход на 100–150 пикс ──────────────────────────
		_retreating = true
		direction = -direction
		_flip(direction)
		var target_x = position.x + direction * randf_range(RETREAT_DIST_MIN, RETREAT_DIST_MAX)
		velocity.x = direction * speed
		animation_player.play("Walk")
		while alive and is_inside_tree():
			var reached = (direction > 0 and position.x >= target_x) or \
						  (direction < 0 and position.x <= target_x)
			if reached:
				break
			await get_tree().process_frame
		_retreating = false
		if not alive or not is_inside_tree():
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
	Sounds.play("Скелет_гибель", global_position)
	await animation_player.animation_finished
	animation_player.play("smoke")
	await animation_player.animation_finished
	Gold.spawn(get_parent(), global_position, gold_coin_count)
	Heart.try_drop(get_parent(), global_position, heart_chance)
	Heart.try_drop_magnet(get_parent(), global_position, magnet_chance)
	Signals.skeleton_killed.emit()
	died.emit()
	animation_player.play("RESET")
	if respawnable:
		_respawn()
	else:
		Global.sceleton_count -= 1
		queue_free()

# Респаун статических скелетов
func _respawn() -> void:
	visible = false  # иначе после дыма он пару секунд стоит как живой
	await get_tree().create_timer(2.0).timeout
	# Не появляться прямо в герое: он получал удар из ниоткуда
	while absf(Signals.player.global_position.x - _home_x) < RESPAWN_CLEARANCE:
		await get_tree().create_timer(0.5).timeout
	visible = true
	alive = true
	_apply_difficulty()
	velocity = Vector2.ZERO
	shop_ref = Signals.shop
	position.x = _home_x
	disable_hit_box.disabled = false
	self.modulate.a = 1.0 # восстанавливаем прозрачность
	_init_direction()
	_run_cycle()

# HitBox скелета перекрылся с HurtBox игрока
func _on_hit_box_area_entered(_area: Area2D) -> void:
	if not alive:
		return
	var player = Signals.player
	if not player or not player.alive:
		return
	# Скелет разбивается о героя и забирает столько HP, сколько осталось у него самого.
	# В подкате герой урона не получает
	player.take_damage(health, global_position.x)
	death()

# Герой ударил скелета (HurtBox скелета перекрылся с HitBox игрока)
func take_damage(amount: int = 0) -> void:
	if not alive:
		return
	health = max(health - amount, 0)
	if health == 0:
		death()
	else:
		Sounds.play("Скелет_ранен", global_position)
