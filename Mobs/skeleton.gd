extends CharacterBody2D

signal died  # этот скелет убит (нужно ночной осаде для подсчёта волны)

@export var speed: int = 50
@export var gold_coin_count: int = 2   # количество монет за уничтожение
@export var shop_damage: int = 15      # Урон наносимый скелетом
@export var respawnable: bool = false  # true — статический скелет (2 шт. в сцене)
@export var max_health: int = 50
@export_range(0.0, 1.0, 0.01) var heart_chance: float = 0.04  # шанс уронить сердечко
@export_range(0.0, 1.0, 0.01) var magnet_chance: float = 0.03  # шанс уронить магнит

const SIZE := 1.33                     # во сколько раз крупнее нарисованного: ростом с героя
const FEET := Vector2(0, 40.5)         # где у него ступни, относительно них и растёт
const SHOP_STOP_DIST: float = 198.0    # отсюда меч втыкается в стену лавки остриём
const RETREAT_DIST_MIN: float = 100.0  # минимальный отход
const RETREAT_DIST_MAX: float = 250.0  # максимальный отход
const RESPAWN_CLEARANCE: float = 250.0  # ближе к герою постоянный скелет не возрождается
const FALL_LIMIT_Y: float = 900.0      # ниже этой точки скелет считается провалившимся (пол ~ 650)
const STRIKE_TIME: float = 0.54        # момент внутри "Atack", когда меч касается стены лавки (см. STRIKE в skeleton_rig.gd)
const BLADE_STUCK: float = 0.09        # на столько клинок застревает в стене
const AFTER_SLIDE: float = 0.4         # столько после подката герой может стоять вплотную без удара
const DIG_TIME := 0.9      # сколько вылезает из земли
const TALL := 72.0         # от земли до макушки в мерках куклы
const STEP_OUT: float = 0.9            # столько выходит из двери дома монстров
const FLOOR_Y: float = 610.0           # высота, на которую его возвращаем

@onready var animation_player = $AnimationPlayer
@onready var anim_flip = $AnimatedSprite2D
@onready var flip_light: Node2D = $Light
@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox
@onready var rig: SkeletonRig = $AnimatedSprite2D/Rig


var hunter: bool = false   # из свиты Короля: встаёт из могилы и гонится за героем, а не идёт к лавке
var rise_time: float = 0.7 # сколько секунд вылезает; всё это время безопасен
var thrown := Vector2.ZERO # вылетел из могилы Короля с такой скоростью; в полёте безопасен
var from_ground: bool = false # вылезает из земли у края леса; пока вылезает, безопасен
var from_door: bool = false # выходит из дома монстров; пока он в проёме, безопасен
var shop_ref = null
var alive = true
var health: int
var direction: int = 1
var _retreating: bool = false
var _home_x: float  # исходная x-позиция, запоминается при старте
var _base_shop_damage: int
var _full_health: int
var _last_slide: int = 0   # каким подкатом его уже сбили
var _slid_under: Area2D    # герой, который проскальзывает сквозь скелета
var _slid_time: float = 0.0
var _knock: float = 0.0    # отброшен молнией: летит вбок с такой скоростью, пока не упадёт
var _knock_time: float = 0.0
var _spin: Tween

func _init() -> void:
	Tuning.apply(self, "skeleton")

func _ready() -> void:
	_grow_up()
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
	if hunter:
		_rise()
		return
	if thrown != Vector2.ZERO:
		await _fly()
		if not alive or not is_inside_tree():
			return
	_init_direction()
	if from_ground:
		await _dig_out()
		if not alive:
			return
	if from_door:
		await _step_out()
		from_door = false
		if not alive:
			return
	_run_cycle()

# Вылезает из земли. Стоит на месте и не бьёт, пока не выберется
func _dig_out() -> void:
	disable_hit_box.disabled = true
	animation_player.play("Pause")
	_glow_after(DIG_TIME)
	await Climb.out(rig, SkeletonRig.GROUND, TALL, DIG_TIME).done
	if alive:
		disable_hit_box.disabled = false

# Глаза и свет загораются, когда голова уже над землёй
func _glow_after(time: float) -> void:
	flip_light.visible = false
	create_tween().tween_callback(flip_light.show).set_delay(time * 0.6)

# Выступает из темноты проёма: сначала видны одни глаза, потом и он сам
func _step_out() -> void:
	disable_hit_box.disabled = true
	animation_player.play("Walk")
	anim_flip.self_modulate = Color(0.03, 0.05, 0.03, 0.0)
	rig.squash = Vector2.ONE * 0.86  # в глубине дома, потому и меньше
	var tween := create_tween()
	tween.tween_property(anim_flip, "self_modulate", Color(0.1, 0.13, 0.1, 1.0), STEP_OUT * 0.4)
	tween.tween_property(anim_flip, "self_modulate", Color.WHITE, STEP_OUT * 0.6)
	tween.parallel().tween_property(rig, "squash", Vector2.ONE, STEP_OUT * 0.6)
	await tween.finished
	if alive:
		disable_hit_box.disabled = false

# Летит кувырком, пока не приземлится
func _fly() -> void:
	disable_hit_box.disabled = true
	_flip(1 if thrown.x >= 0.0 else -1)
	animation_player.play("Walk")
	velocity = thrown
	var spin := create_tween()
	spin.tween_property(rig, "rotation", TAU * signf(thrown.x), 1.1)
	rig.squash = Vector2.ONE * 0.15   # вырастает на лету
	create_tween().tween_property(rig, "squash", Vector2.ONE, 0.25)
	var flown := 0.0
	while alive and is_inside_tree() and flown < 4.0 and (flown < 0.2 or not is_on_floor()):
		await get_tree().physics_frame
		flown += get_physics_process_delta_time()
	if not is_inside_tree():
		return
	spin.kill()
	rig.rotation = 0.0
	thrown = Vector2.ZERO
	if alive:
		disable_hit_box.disabled = false
		Juice.spray(Vector2(global_position.x, Gib.GROUND - 3.0), Spray.DUST, 5, Vector2.UP)

## Молния отшвыривает: летит кувырком, в полёте безопасен. Кто ещё вылезает или выходит из двери — не летит
func knock(push: Vector2) -> void:
	if not alive or _knock != 0.0 or thrown != Vector2.ZERO or disable_hit_box.disabled:
		return
	_knock = push.x
	_knock_time = 0.0
	velocity.y = push.y
	disable_hit_box.set_deferred("disabled", true)
	_spin = create_tween()
	_spin.tween_property(rig, "rotation", TAU * signf(push.x), 0.9)

func _land_knock(delta: float) -> void:
	_knock_time += delta
	if _knock_time < 0.15 or not is_on_floor():
		return
	_knock = 0.0
	if _spin:
		_spin.kill()
	rig.rotation = 0.0
	if alive:
		disable_hit_box.set_deferred("disabled", false)
		Juice.spray(Vector2(global_position.x, Gib.GROUND - 3.0), Spray.DUST, 5, Vector2.UP)

# Увеличивает рисунок, свет и зоны удара. Здесь, а не в сцене: от неё унаследован Король, у него свой рост
func _grow_up() -> void:
	for part in [anim_flip, flip_light, $SmokeSprite]:
		part.position = FEET + (part.position - FEET) * SIZE
		part.scale *= SIZE
	for box in [$AtackDirection/DamageBox/HurtBox, $AtackDirection/DamageBox/HitBox]:
		box.scale *= SIZE

# В первые дни скелеты слабее, потом крепнут (см. game.gd, «Сложность»)
func _apply_difficulty() -> void:
	_full_health = roundi(max_health * Global.difficulty)
	health = _full_health
	shop_damage = maxi(roundi((_base_shop_damage + randi_range(-5, 5)) * Global.difficulty * Balance.difficulty("skeleton_damage")), 1)

# Вычисляет начальное направление к магазину
func _init_direction() -> void:
	direction = -1 if position.x > 0 else 1
	_flip(direction)

# Флипает спрайт и свет по направлению
func _flip(d: int) -> void:
	anim_flip.flip_h = d < 0
	flip_light.scale.x = d * SIZE

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if hunter and alive:
		_hunt(delta)
	velocity.x += _knock  # к обычному шагу: ходьба об отбросе не знает
	move_and_slide()
	velocity.x -= _knock
	if _knock != 0.0:
		_land_knock(delta)
	_safeguard()
	_check_after_slide(delta)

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
	if not hunter and thrown == Vector2.ZERO and not _retreating and shop_ref:
		var correct_dir: int = -1 if global_position.x > 0 else 1
		if correct_dir != direction and abs(global_position.x) > 200.0:
			direction = correct_dir
			_flip(direction)
			velocity.x = direction * speed

# ─── Свита Короля ────────────────────────────────────────────────────────────

func _rise() -> void:
	add_to_group("hunters")
	disable_hit_box.disabled = true
	anim_flip.self_modulate = Juice.GHOST
	_flip(_to_hero())
	animation_player.play("Pause")
	_glow_after(rise_time)
	Climb.out(rig, SkeletonRig.GROUND, TALL, rise_time)
	var grave := Vector2(global_position.x, Gib.GROUND - 3.0)
	Juice.ground(GroundFx.PILLAR, grave, 210.0, Juice.GRAVE, rise_time + 0.3)
	Juice.spray(grave, Spray.STONES, 9, Vector2.UP)
	Juice.spray(grave, Spray.SOULS, 8, Vector2.UP)

func _to_hero() -> int:
	var dx: float = Signals.player.global_position.x - global_position.x if is_instance_valid(Signals.player) else 0.0
	return direction if absf(dx) < 6.0 else int(signf(dx))

func _hunt(delta: float) -> void:
	if rise_time > 0.0:
		rise_time -= delta
		velocity.x = 0.0
		if rise_time <= 0.0:
			disable_hit_box.disabled = false
			animation_player.play("Walk")
		return
	if _to_hero() != direction:
		direction = -direction
	_flip(direction)
	velocity.x = direction * speed

# Король пал — свита рассыпается, но не вся разом
func crumble() -> void:
	await get_tree().create_timer(randf_range(0.1, 0.9), false).timeout
	if alive:
		death()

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
		while alive and animation_player.current_animation == "Atack" and animation_player.current_animation_position < STRIKE_TIME:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if not alive:
			return
		if shop_ref:
			_stick_blade()
			shop_ref.take_hit(shop_damage, global_position.x, false, rig.sword_tip())
		if animation_player.current_animation == "Atack":
			await animation_player.animation_finished  # опускает меч
		if not alive:
			return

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

# Меч упёрся в стену: замах на миг замирает
func _stick_blade() -> void:
	animation_player.speed_scale = 0.0
	create_tween().tween_callback(animation_player.set.bind("speed_scale", 1.0)).set_delay(BLADE_STUCK)

# Смерть скелета
func death() -> void:
	alive = false
	disable_hit_box.set_deferred("disabled", true)  # ← было: disable_hit_box.disabled = true
	velocity.x = 0.0
	_fall_apart()
	animation_player.play("Death")
	Sounds.play("Скелет_гибель", global_position)
	await animation_player.animation_finished
	animation_player.play("smoke")
	await animation_player.animation_finished
	Gold.spawn(get_parent(), global_position, gold_coin_count * Gold.plenty)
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

func _fall_apart() -> void:
	var dir := Juice.away_from_hero(global_position)
	var chest := global_position + Vector2(0, -30)
	rig.shatter(dir)
	_show_eye_lights(false)
	Juice.spray(chest, Spray.BONES, 14, Vector2(dir, -0.8))
	Juice.kill(chest)

# Огоньки глаз — отдельные лампы, без черепа они висели бы в воздухе
func _show_eye_lights(on: bool) -> void:
	for eye_light in [$Light/PointLight2D2, $Light/PointLight2D3]:
		eye_light.visible = on

# Респаун статических скелетов
func _respawn() -> void:
	visible = false  # иначе после дыма он пару секунд стоит как живой
	await get_tree().create_timer(2.0).timeout
	# Не появляться прямо в герое: он получал удар из ниоткуда
	while absf(Signals.player.global_position.x - _home_x) < RESPAWN_CLEARANCE:
		await get_tree().create_timer(0.5).timeout
	visible = true
	rig.visible = true
	_show_eye_lights(true)
	alive = true
	_apply_difficulty()
	velocity = Vector2.ZERO
	shop_ref = Signals.shop
	position.x = _home_x
	self.modulate.a = 1.0 # восстанавливаем прозрачность
	_init_direction()
	await _dig_out()
	if not alive:
		return
	_run_cycle()

# HitBox скелета перекрылся с HurtBox игрока
func _on_hit_box_area_entered(area: Area2D) -> void:
	if not alive:
		return
	var player = Signals.player
	if not player or not player.alive:
		return
	if player.state == player.SLIDE:
		_slid_under = area
		_slid_time = 0.0
		_hit_by_slide(player)
		return
	_crash_into(player)

func _crash_into(player: Node) -> void:
	# Скелет разбивается о героя и забирает столько HP, сколько осталось у него самого,
	# а на средней и высокой сложности — вдвое и больше (levels.gd)
	player.take_damage(roundi(health * Balance.difficulty("skeleton_damage")), global_position.x)
	death()

# Подкат закончился внутри скелета, и герой не ушёл: сталкиваются как обычно
func _check_after_slide(delta: float) -> void:
	if not alive or not is_instance_valid(_slid_under):
		return
	var player = Signals.player
	if player.state == player.SLIDE:
		return
	if not $AtackDirection/DamageBox/HitBox.overlaps_area(_slid_under):
		_slid_under = null
		return
	_slid_time += delta
	if _slid_time >= AFTER_SLIDE:
		_slid_under = null
		if player.alive:
			_crash_into(player)

# Подкат отнимает долю полного здоровья (растёт в лавке). Герой проскальзывает насквозь и урона не получает
func _hit_by_slide(player: Node) -> void:
	if _last_slide == player.slide_number:
		return
	_last_slide = player.slide_number
	Juice.sword_hit(global_position, signf(player.velocity.x), 1)
	take_damage(ceili(_full_health * player.slide_power - 0.001))

# Герой ударил скелета (HurtBox скелета перекрылся с HitBox игрока)
func take_damage(amount: int = 0) -> void:
	if not alive:
		return
	health = max(health - amount, 0)
	Juice.number(global_position + Vector2(0, -85), amount)
	if health == 0:
		death()
	else:
		Sounds.play("Скелет_ранен", global_position)
		var dir := Juice.away_from_hero(global_position)
		Juice.flash(rig)
		Juice.squash(rig, dir, 0.28)
		Juice.spray(global_position + Vector2(0, -30), Spray.BONES, 5, Vector2(dir, -0.8))
