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
	DEATH,
	LASER
}
const SPEED: float = 100.0
const JUMP_VELOCITY: float = -400.0

@export var max_health: int  = 100           ## Здоровье
@export var max_lives: int = 5               ## Максимальное количество жизней
@export var recovery_health: float = 0.2     ## Скорость восстановления здоровья 0.0 - 1.0
@export var rebound: int = 100               ## Скорость отскока при получении урона
@export var shop_recovery: float = 3.0       ## Во сколько раз быстрее лечится герой возле лавки
@export var hit_stun: float = 0.2            ## Сколько секунд герой не управляется после удара
@export var diamond_cost: int = 1            ## Цена магического шара (алмазы)
@export var laser_cost: int = 10             ## Цена магического лазера (звёзды ⭐)
@export var laser_boss_damage: int = 150     ## Урон лазера боссу (скелеты гибнут сразу)
@export var laser_radius: float = 600.0      ## Радиус действия лазера вокруг лавки
@export var magnet_time: float = 20.0        ## Сколько секунд работает магнит (автосбор монет)


@onready var anim = $AnimatedSprite2D
@onready var animation = $AnimationPlayer
@onready var flip_atack_collision = $AtackDirection
@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox
@onready var light: Node2D = $Light
@onready var hud: GameHUD = $"../../UI/HUD"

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
var laser_unlocked: bool = false   # дар Лунного Шара получен (пал первый дом)
var laser_charged: bool = false    # один заряд, восстанавливается с наступлением ночи
var laser_spare: int = 0           # запасные заряды, покупаются за билеты
var sword_bonus: int = 0           # прибавка к урону меча, покупается в лавке
var life_fill: float = 0.0         # насколько наполнено сердечко новой жизни, 0..1
var magnet_left: float = 0.0       # сколько секунд ещё работает магнит
var near_shop: bool = false        # герой в зоне лавки (сообщает game.gd)
var _stun_left: float = 0.0        # остаток оглушения после удара
var _atack_buffered: bool = false  # атаку нажали во время оглушения

func _ready() -> void:
	_setup_laser_key()
	Signals.player = self
	self.add_to_group("player")
	light.add_to_group("entity_lights")
	health = max_health
	disable_hit_box.disabled = true
	var sword_sounds := SwordSounds.new()
	sword_sounds.animation = animation
	add_child(sword_sounds)
	StepSounds.add(self, $AnimatedSprite2D/Rig, _step_sound)

# У лавки вытоптано, дальше трава. Нет одного файла — звучит другой
func _step_sound() -> String:
	var ground := "Шаг_земля" if near_shop else "Шаг_трава"
	if Sounds.has(ground):
		return ground
	return "Шаг_трава" if near_shop else "Шаг_земля"

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	magnet_left = maxf(magnet_left - delta, 0.0)
	if alive:
		add_health += recovery_health/10 * (shop_recovery if near_shop else 1.0) # /10 для уменьшения скорости восстановления 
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
			damage_state(delta)
		DEATH:
			death_state()
		LASER:
			laser_state()
	
	if velocity.y > 0:
		animation.play("Fall")
		
	move_and_slide()

# Порция лечения. Пока герой ранен, она идёт в здоровье, а при 100% — наполняет
# сердечко в HUD, как стакан. Полное сердечко = +1 жизнь, здоровье не тратится
func add_lives_health():
	add_health = 0.0
	if health != max_health:
		health = mini(health + 5, max_health)
		Signals.player_health_changed.emit(health)
	elif lives < max_lives:
		life_fill += 5.0 / max_health
		if life_fill >= 0.999:
			life_fill = 0.0
			lives += 1
			Signals.player_died.emit(lives)  # обновляет счётчик и сердечко в HUD
			Sounds.ui("Новая_жизнь")
			hud.hint("+1 жизнь ❤")
		else:
			Signals.life_fill_changed.emit(life_fill)

func needs_life() -> bool:
	return lives < max_lives or health < max_health

# Красное сердечко: +1 жизнь, а если жизней максимум — полное здоровье
func add_life() -> void:
	if not alive:
		return
	if lives < max_lives:
		lives += 1
		Signals.player_died.emit(lives)  # обновляет счётчик жизней в HUD
		hud.hint("+1 жизнь ❤")
	else:
		health = maxi(health, max_health)
		hud.hint("Здоровье восстановлено ❤")
	Signals.player_health_changed.emit(health)

# Магнит: монетки сами летят к герою. Второй магнит заводит время заново
func take_magnet() -> void:
	magnet_left = magnet_time
	hud.hint("Магнит: монетки летят к тебе %d сек 🧲" % roundi(magnet_time))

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
	if (Input.is_action_just_pressed("atack") or _atack_buffered) and atack_cooldown:
		state = ATTACK
	_atack_buffered = false
	if Input.is_action_just_pressed("super_atack") and atack_cooldown:
		if hud.diamond_count >= diamond_cost:
			state = ATTACK3
		else:
			hud.hint("Для шара нужен алмаз: %d 💎" % diamond_cost)
	if Input.is_action_just_pressed("laser") and atack_cooldown and _can_cast_laser():
		state = LASER

func block_state():
	velocity.x = 0
	animation.play("Block")
	# Не just_released: кнопку могли отпустить во время паузы, и щит залипал
	if not Input.is_action_pressed("block"):
		state = MOVE

func slide_state():
	animation.play("Slide")
	await animation.animation_finished
	_finish_state(SLIDE)

# Возврат в MOVE, только если действие не прервали (например, ударом врага)
func _finish_state(finished: int) -> bool:
	if state != finished:
		return false
	state = MOVE
	return true

func atack_state():
	damage_current = 10
	if Input.is_action_just_pressed("atack"):
		state = ATTACK1
	velocity.x = 0
	animation.play("Atack")
	await animation.animation_finished
	if _finish_state(ATTACK):
		atack_freeze()

func atack_1_state():
	damage_current = 20
	if Input.is_action_just_pressed("atack"):
		state = ATTACK2
	animation.play("Atack1")
	await animation.animation_finished
	if _finish_state(ATTACK1):
		atack_freeze()

func atack_2_state():
	damage_current = 20
	animation.play("Atack2")
	await animation.animation_finished
	if _finish_state(ATTACK2):
		atack_freeze()

func atack_3_state():
	velocity.x = 0
	damage_current = 30
	animation.play("Atack3")
	await animation.animation_finished
	_finish_state(ATTACK3)

# ─── Магический лазер ────────────────────────────────────────────────────────

# Клавиша по умолчанию — E. Если действие "laser" есть в Input Map, берётся оно.
func _setup_laser_key() -> void:
	Global.ensure_key("laser", KEY_E)

# Первый разрушенный дом пробуждает дар — сразу с зарядом
func unlock_laser() -> void:
	laser_unlocked = true
	laser_charged = true

func recharge_laser() -> void:
	if laser_unlocked and not laser_charged:
		laser_charged = true
		notify_laser()
		hud.hint("Лунный Шар зарядил лазер ⚡")

func notify_laser() -> void:
	Signals.laser_changed.emit(laser_unlocked, laser_charged, laser_spare)

func _has_laser_charge() -> bool:
	return laser_charged or laser_spare > 0

func _can_cast_laser() -> bool:
	if not laser_unlocked:
		hud.hint("Дар Лунного Шара ещё спит... Разрушь дом монстров")
	elif not _has_laser_charge():
		hud.hint("Лазер зарядится с наступлением ночи")
	elif hud.skill_count < laser_cost:
		hud.hint("Для лазера нужно %d ⭐" % laser_cost)
	elif abs(global_position.x - Signals.shop.global_position.x) > laser_radius:
		hud.hint("Лазер работает только у лавки")
	elif _laser_targets().is_empty():
		hud.hint("У лавки нет врагов")
	else:
		return true
	return false

func _laser_targets() -> Array:
	var shop_x: float = Signals.shop.global_position.x
	var enemies := get_tree().get_nodes_in_group("skeletons") + get_tree().get_nodes_in_group("bosses")
	return enemies.filter(func(sk):
		return sk.alive and abs(sk.global_position.x - shop_x) <= laser_radius)

func laser_state():
	velocity.x = 0
	animation.play("Atack3")  # выстрел — в bullet_damage(), его вызывает анимация
	await animation.animation_finished
	_finish_state(LASER)

func _fire_laser() -> void:
	var targets := _laser_targets()
	if not _has_laser_charge() or targets.is_empty() or not hud.try_spend_skill(laser_cost):
		return
	# Сначала ночной заряд: он восстановится сам, запасной — нет
	if laser_charged:
		laser_charged = false
	else:
		laser_spare -= 1
	notify_laser()
	Sounds.play("Лазер", global_position, 0.0)
	MagicLaser.fire(get_parent(), Vector2(Signals.shop.global_position.x, global_position.y), laser_radius)
	for sk in targets:
		if sk.is_in_group("bosses"):
			sk.take_damage(laser_boss_damage)
		else:
			sk.death()

func combo_1():
	combo = true
	await animation.animation_finished
	combo = false

func atack_freeze():
	atack_cooldown = false
	await get_tree().create_timer(freeze_atack).timeout
	atack_cooldown = true

func damage_state(delta: float) -> void:
	if not alive: return
	animation.play("Damage")
	if Input.is_action_just_pressed("atack"):
		_atack_buffered = true  # ударит сразу, как только придёт в себя
	velocity.x = move_toward(velocity.x, 0.0, rebound / hit_stun * delta)
	_stun_left -= delta
	if _stun_left <= 0.0:
		state = MOVE

# from_x — откуда пришёл удар: героя толкает в противоположную сторону
func damage_animation(from_x: float) -> void:
	var push: float
	if is_nan(from_x) or from_x == global_position.x:
		push = 1.0 if anim.flip_h else -1.0
	else:
		push = signf(global_position.x - from_x)
	velocity.x = push * rebound
	_stun_left = hit_stun
	_atack_buffered = false
	# Удар мог прервать замах — выключаем меч, иначе он останется активным
	disable_hit_box.set_deferred("disabled", true)
	self.modulate = Color(1,0,0,1)
	create_tween().tween_property(self, "modulate", Color(1,1,1,1), 0.1)

func death_state():
	if not alive:
		return
	alive = false
	velocity.x = 0
	Sounds.ui("Герой_гибель")  # доиграет и в главном меню
	var tree = get_tree()
	animation.play("Death")
	await animation.animation_finished
	# Остановка игры
	tree.change_scene_to_file("res://UI/MainMenu/main.tscn")

func take_damage(enemy_damage: int, from_x: float = NAN) -> void:
	if not alive:
		return
	# Если игрок блокирует или скользит, уменьшаем урон
	if state == BLOCK:
		Sounds.play("Щит", global_position)
		enemy_damage /= 5
	elif state == SLIDE:
		return
	if enemy_damage <= 0:
		return  # щит поглотил удар целиком

	var blocked := state == BLOCK
	# Устанавливаем состояние урона
	state = DAMAGE
	damage_animation(from_x)
	# Вычисляем оставшийся урон после вычитания из текущего здоровья
	var remaining_damage = enemy_damage - health
	# Здоровье кончилось (в том числе ровно до нуля)
	if remaining_damage >= 0:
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
	if not blocked and state != DEATH:
		Sounds.play("Герой_ранен", global_position)
	# Отправляем сигнал о количестве здоровья
	Signals.player_health_changed.emit(health)

# Укус паучка: без оглушения и отскока, иначе стая обездвижит героя.
# Щит и подкат защищают полностью
func take_sting(amount: int) -> void:
	if not alive or state == BLOCK or state == SLIDE:
		return
	if health <= amount:
		take_damage(amount)  # последняя капля — обычный путь: жизни, смерть
		return
	health -= amount
	modulate = Color(1.0, 0.5, 0.5)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
	Signals.player_health_changed.emit(health)

func bullet_damage() -> void:
	if state == LASER:
		_fire_laser()
		return
	if not hud.try_spend_diamond(diamond_cost):
		return
	Sounds.play("Магический_шар", global_position)
	var bullet_dir := -1 if anim.flip_h else 1
	Bullet.bullet_spawn(get_parent(), global_position, bullet_dir)

func _on_hit_box_area_entered(area: Area2D) -> void:
	# area = Enemy HurtBox -> DamageBox -> AtackDirection -> Mushroom
	var target = area.get_parent().get_parent().get_parent()
	if target.has_method("take_damage"):
		Sounds.play("Меч_попадание", area.global_position)
		target.take_damage(damage_current + sword_bonus)
