extends CharacterBody2D

@export var speed: float = 80.0          ## Скорость Моба
@export var damage: int = 25             ## Наносимый урон
@export_range(0.0, 1.0, 0.01) var touch_damage: float = 0.5  ## Какую долю полного здоровья теряет герой, налетев на гриба
@export var touch_push: float = 450.0    ## С какой скоростью его при этом отбрасывает (обычный удар — 100)
@export var patrol_range: float = 450.0  ## Патрулируемая бласть
@export var recover_time: float = 0.2    ## Время следующей атаки
@export var pause_respawn: float = 4.0    ## Пауза перед респавном Моба
var rest_more: float = 0.0                 # на болоте отдыхает дольше (swamp.gd)
@export var gold_coin_count: int = 5     ## Количество выпадающих монет
@export var diamond_coin_count: int = 1  ## Количество выпадающих алмазов
@export_range(0.0, 1.0, 0.01) var heart_chance: float = 0.12  ## Шанс уронить сердечко
@export_range(0.0, 1.0, 0.01) var magnet_chance: float = 0.1  ## Шанс уронить магнит
@export var respavn_mob: bool = false    ## Место спауна Моба
@export_group("Приёмы")
@export var blink_day: int = 3            ## С какого дня гриб прыгает герою за спину
@export var blink_interval: float = 4.0   ## Как часто прыгает поначалу (сек)
@export var gas_day: int = 6              ## С какого дня ещё и выпускает ядовитый газ
@export var blink_interval_late: float = 2.5 ## Как часто прыгает с этого дня (сек)
@export var gas_interval: float = 9.0     ## Как часто выпускает газ (сек)
@export var gas_radius: float = 115.0     ## Докуда расползается газ в обе стороны
@export_group("")

@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var flip_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var flip_point: Node2D = $AtackDirection
@onready var flip_light: Node2D = $Light
@onready var rig: MushroomRig = $AnimatedSprite2D/Rig

enum State { DUTY, PATROL_TURN, RETURN, CHASE, ATTACK, RECOVER, DAMAGE, DEATH, BLINK, GAS, GROW, HIDE }

const GROW_TIME := 1.1       # вырастает из земли; пока растёт, не ранит и сам неуязвим
const TALL := 62.0            # от земли до макушки в мерках куклы
const BLINK_TIME := 0.18      # приседает, а сам прыжок мгновенный
const BLINK_DIST := 240.0     # дальше от героя не прыгает
const BEHIND := 52.0          # где встаёт: в пределах своего удара
const GAS_TIME := 1.1         # раздувается перед выдохом: время отбежать. Ударом газ не остановить
const GAS_LENGTH := 1.5
const GAS_SIZE := 0.35        # на сколько вырастает: 0.35 — на треть
const GAS_TINT := Color(0.6, 1.35, 0.5)
const WORLD_EDGE := 5500.0
const TOUCH_DIST := 32.0      # ближе герой упирается в гриба
const TOUCH_PAUSE := 1.0      # так часто столкновение ранит, если не отходить (сек)
const PUSH_OUT := 400.0       # как быстро героя выталкивает, если он оказался внутри (пикс/с)

var state := State.DUTY:
	set(value):
		state = value
		_on_enter_state(state)

var patrol_origin: float
var home_origin: float
var patrol_dir: int = 1
var player_on_collision: bool = false
var player_on_atack: bool = false
var spavn_position_x: float = 690.0  # ходит на 225 в обе стороны и видит на 263: ближе 200 к лавке (trade_distance) героя не замечает
var spavn_position_y: float = 625.0
var rebound: int = 200 # дальность отскока при получении урона
var _state_time: float = 0.0
var _blink_left: float = 1.0  # сколько осталось до следующего прыжка и до газа
var _gas_left: float = 3.0
var _gassed: bool = false
var _touch_left: float = 0.0  # сколько ещё столкновение не ранит
var _slid_through: bool = false  # герой заехал в гриба подкатом: пока не выйдет, не ранит
var _jolt: float = 0.0       # раздутого ударили: дёрнулся, 1 — только что
var _jolt_dir: float = 0.0
var _hiding: bool = false    # спрятался в землю от огненного цветка
var _held: bool = false # герой бьёт серией: гриб стоит под мечом, отлетит после последнего удара

func _init() -> void:
	Tuning.apply(self, "mushroom")

func _ready() -> void:
	add_to_group("mushrooms")
	grow()
	home_origin = position.x
	patrol_origin = position.x
	flip_light.add_to_group("entity_lights")
	state = State.DUTY
	disable_hit_box.set_deferred("disabled", true)
	self.modulate.a = 1.0 # Убираем прозрачность

# Гриб крепнет с каждым днём (на сколько — в balance.gd). Мёртвый — когда вернётся
func grow() -> void:
	if state != State.DEATH:
		$Mob_health.set_max(Levels.mushroom_health())

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_state_time += delta
	if player_on_collision:  # готовится, только пока видит героя
		_blink_left -= delta
		_gas_left -= delta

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
			_special_move()
		State.BLINK:
			velocity.x = 0.0
			_blink()
		State.GAS:
			velocity.x = 0.0
			_gas()
		State.DAMAGE:
			# velocity управляется tween-ом из damage_animation()
			if _held and not _hero_swings():
				_held = false
				_enter_damage()
		_:
			velocity.x = 0.0

	move_and_slide()
	_touch_hero(delta)


# Сквозь гриба не пройти: он ранит и отталкивает. Подкатом — насквозь и без урона
func _touch_hero(delta: float) -> void:
	_touch_left -= delta
	var hero = Signals.player
	if state in [State.DEATH, State.GROW, State.HIDE] or not is_instance_valid(hero) or not hero.alive:
		return
	var dx: float = hero.global_position.x - global_position.x
	if absf(dx) >= TOUCH_DIST or absf(hero.global_position.y - global_position.y) > 80.0:
		_slid_through = false
		return
	if hero.state == hero.SLIDE:
		_slid_through = true
		return
	var side := 1.0 if dx >= 0.0 else -1.0
	hero.global_position.x = move_toward(hero.global_position.x, global_position.x + side * TOUCH_DIST, PUSH_OUT * delta)
	if _slid_through or _touch_left > 0.0:
		return
	_touch_left = TOUCH_PAUSE
	Juice.spray(global_position + Vector2(side * 18.0, -35.0), Spray.SPORES, 12, Vector2(side, -0.5))
	hero.take_damage(roundi(hero.max_health * touch_damage), global_position.x, touch_push)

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
	_state_time = 0.0
	rig.cap_hop = 0.0
	rig.modulate = Color.WHITE
	if s not in [State.DAMAGE, State.DEATH]:
		rig.squash = Vector2.ONE  # приём могли прервать на полпути
	match s:
		State.DUTY:        _enter_duty()
		State.PATROL_TURN: _enter_patrol_turn()
		State.RETURN:      _enter_return()
		State.CHASE:       _enter_chase()
		State.ATTACK:       _enter_atack()
		State.RECOVER:     _enter_recover()
		State.DAMAGE:      _enter_damage()
		State.DEATH:       _enter_death()
		State.BLINK:       _enter_blink()
		State.GAS:         _enter_gas()
		State.GROW:        _enter_grow()
		State.HIDE:        _enter_hide()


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
	Sounds.play("Гриб_атака", global_position)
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
	_next_move()


func _enter_damage() -> void:
	_held = _combo_goes_on()
	if _held:
		velocity.x = 0.0
	else:
		damage_animation()
	_play_damage.call_deferred()  # не сразу: удар приходит посреди расчёта физики
	await animation.animation_finished
	if state != State.DAMAGE or _held:
		return
	_next_move()


# Новый удар начинает оглушение сначала, иначе отскок обрывается
func _play_damage() -> void:
	if state == State.DAMAGE or _swelling():
		animation.play("Damage")
		animation.seek(0.0)
	if state == State.GAS:
		animation.queue("Idle")


# ─── Приёмы: прыжок за спину и газ ───────────────────────────────────────────

# Начинает приём, если он уже выучен (день) и готов. Газ реже, поэтому он важнее
func _special_move() -> bool:
	var hero = Signals.player
	if not player_on_collision or not is_instance_valid(hero) or not hero.alive:
		return false
	var dx: float = global_position.x - hero.global_position.x
	if Global.day >= gas_day and _gas_left <= 0.0 and absf(dx) < gas_radius * 0.8:
		_gas_left = gas_interval * randf_range(0.8, 1.2)
		state = State.GAS
		return true
	# Уже за спиной — незачем: дождётся, пока герой повернётся, и прыгнет снова
	if Global.day >= blink_day and _blink_left <= 0.0 and absf(dx) < BLINK_DIST and dx * _hero_side() > 0.0:
		_blink_left = (blink_interval_late if Global.day >= gas_day else blink_interval) * randf_range(0.8, 1.2)
		state = State.BLINK
		return true
	return false

# Куда смотрит герой: 1 — вправо, -1 — влево
func _hero_side() -> float:
	return -1.0 if Signals.player.anim.flip_h else 1.0

func _enter_blink() -> void:
	_apply_dir(_dir_to_player())
	disable_hit_box.set_deferred("disabled", true)
	animation.play("Idle")

# Присел — и он уже за спиной: между точками только облачко спор. Дальше обычный удар с замахом
func _blink() -> void:
	var k := minf(_state_time / BLINK_TIME, 1.0)
	rig.squash = Vector2(1.0 + 0.35 * k, 1.0 - 0.45 * k)
	if _state_time < BLINK_TIME:
		return
	var hero = Signals.player
	if not is_instance_valid(hero) or not hero.alive:
		state = State.RETURN
		return
	var from := global_position
	global_position.x = clampf(hero.global_position.x - _hero_side() * BEHIND, -WORLD_EDGE, WORLD_EDGE)
	_show_blink(from, global_position)
	state = State.ATTACK
	Juice.squash(rig, -_dir_to_player(), 0.3)

func _show_blink(from: Vector2, to: Vector2) -> void:
	Juice.spray(from + Vector2(0, -30), Spray.SPORES, 18, Vector2.UP)
	Juice.spray(to + Vector2(0, -30), Spray.SPORES, 22, Vector2.UP)
	for i in range(1, 5):  # дуга спор через голову героя: видно, куда он делся
		var t := i / 5.0
		Juice.spray(from.lerp(to, t) + Vector2(0, -30.0 - sin(t * PI) * 85.0), Spray.SPORES, 4, Vector2(signf(to.x - from.x), 0.0))
	Juice.ground(GroundFx.WAVE, Vector2(to.x, Gib.GROUND - 3.0), 55.0, Juice.MOON, 0.3)
	Juice.flash(rig, Juice.MOON, 0.12)
	Sounds.play("Гриб_прыжок", to)

func _enter_gas() -> void:
	_gassed = false
	_jolt = 0.0
	disable_hit_box.set_deferred("disabled", true)
	animation.play("Idle")
	Juice.ground(GroundFx.WARNING, Vector2(global_position.x, Gib.GROUND - 3.0), gas_radius, Juice.POISON, GAS_TIME)

# Начал раздуваться — газ выйдет в любом случае: бьют его, убили или герой убежал
func _swelling() -> bool:
	return state == State.GAS and not _gassed

# Растёт, зеленеет и дрожит всё сильнее, потом выдыхает газ и сдувается.
# От удара дёргается, но не отлетает: газ должен выйти там, где нарисован круг
func _gas() -> void:
	_jolt = move_toward(_jolt, 0.0, get_physics_process_delta_time() / 0.25)
	rig.rotation = _jolt_dir * _jolt * 0.2
	if _state_time < GAS_TIME:
		var k := smoothstep(0.0, GAS_TIME * 0.85, _state_time)
		var pulse := sin(_state_time * 14.0) * 0.05 * k        # раздувается толчками, как шарик
		var shiver := sin(_state_time * 60.0) * 0.03 * k
		rig.squash = Vector2.ONE * (1.0 + GAS_SIZE * k + pulse) + Vector2(shiver + 0.1 * k, 0.0) + Vector2(0.16, -0.16) * _jolt
		rig.cap_hop = absf(sin(_state_time * 28.0)) * 1.5 * k
		rig.modulate = Color.WHITE.lerp(GAS_TINT, k)
		if randf() < 0.25 * k:  # из-под шляпки уже сочится
			Juice.spray(global_position + Vector2(randf_range(-35.0, 35.0), -50.0), Spray.GOO, 1, Vector2.UP)
		return
	if not _gassed:
		_gassed = true
		_release_gas()
	var back := 1.0 - smoothstep(0.0, GAS_LENGTH - GAS_TIME, _state_time - GAS_TIME)
	rig.squash = Vector2(1.0 + 0.25 * back, 1.0 - 0.35 * back)  # сдулся
	rig.modulate = Color.WHITE.lerp(GAS_TINT, back * 0.5)
	rig.cap_hop = 9.0 * back
	if _state_time >= GAS_LENGTH:
		_next_move()

func _release_gas() -> void:
	GasCloud.release(get_parent(), Vector2(global_position.x, Gib.GROUND - 3.0), gas_radius)
	Juice.spray(global_position + Vector2(0, -55), Spray.GOO, 22, Vector2.UP)
	Juice.shake_at(global_position, 0.25)

# Раздутого убили: газ выйдет из упавшего, когда круг на земле заполнится
func _burst(left: float) -> void:
	rig.modulate = GAS_TINT
	await get_tree().create_timer(left, false).timeout
	_release_gas()
	rig.modulate = Color.WHITE
	create_tween().tween_property(rig, "squash", Vector2.ONE, 0.2)

# Что делать, когда удар, приём или оглушение закончились
func _next_move() -> void:
	if _special_move():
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
	Gold.spawn(get_parent(), global_position, gold_coin_count * Gold.plenty, 280.0, 480.0)
	Diamond.spawn(get_parent(), global_position, diamond_coin_count, 120.0, 580.0)
	Heart.try_drop(get_parent(), global_position, heart_chance)
	Heart.try_drop_magnet(get_parent(), global_position, magnet_chance)
	Signals.mushroom_killed.emit()
	await get_tree().create_timer(pause_respawn + rest_more, false).timeout   # на паузе и в лавке не считаем
	while _hiding:
		await get_tree().create_timer(0.3, false).timeout
	_respawn()


func _respawn() -> void:
	self.modulate.a = 1.0 # восстанавливаем прозрачность после death
	visible = true
	rig.capped(true)
	var side = 1 if respavn_mob else -1
	position = Vector2(spavn_position_x * side, spavn_position_y)
	velocity = Vector2.ZERO
	home_origin = position.x
	patrol_origin = position.x
	$Mob_health.reset()
	state = State.GROW
	grow()


# Сначала из земли показывается маленькая шляпка, потом гриб поднимается и раздаётся в росте
func _enter_grow() -> void:
	animation.play("Idle")
	disable_hit_box.set_deferred("disabled", true)
	flip_light.visible = false
	create_tween().tween_callback(flip_light.show).set_delay(GROW_TIME * 0.6)
	await Climb.out(rig, MushroomRig.GROUND, TALL, GROW_TIME, 0.4).done
	Juice.squash(rig, 0.0, 0.14)
	_touch_left = TOUCH_PAUSE  # мог вырасти прямо под героем
	if _hiding:
		state = State.HIDE
	elif player_on_atack:
		state = State.ATTACK
	else:
		state = State.CHASE if player_on_collision else State.DUTY

## Огненный цветок горит (BG/Nights/fern_flower.gd): гриб боится его света и уходит в землю, дорога свободна
func hide_away() -> void:
	_hiding = true
	if state not in [State.DEATH, State.GROW, State.HIDE]:
		state = State.HIDE

func come_back() -> void:
	_hiding = false
	if state == State.HIDE:
		_respawn()

func _enter_hide() -> void:
	animation.play("Idle")
	disable_hit_box.set_deferred("disabled", true)
	flip_light.visible = false
	await Climb.into(rig, MushroomRig.GROUND, TALL, GROW_TIME, 0.4).done
	if state == State.HIDE:
		visible = false

# ─── Урон / Смерть ───────────────────────────────────────────────────────────

func take_damage(amount: int) -> void:
	if state in [State.GROW, State.HIDE]:
		return
	if state != State.DEATH:
		Juice.number(global_position + Vector2(0, -100), amount)
	$Mob_health.take_damage(amount)

func _on_hit_box_area_entered(area: Area2D) -> void:
	# area = Enemy HurtBox -> DamageBox -> AtackDirection -> Player
	var target = area.get_parent().get_parent().get_parent()
	if target.has_method("take_damage"):
		target.take_damage(roundi(damage * Global.difficulty), global_position.x)

func _on_mob_health_damage_received() -> void:
	if state != State.DEATH:
		Sounds.play("Гриб_ранен", global_position)
		var dir := Juice.away_from_hero(global_position)
		Juice.flash(rig)
		Juice.spray(global_position + Vector2(0, -40), Spray.SPORES, 10, Vector2(dir, -0.6))
		if _swelling():
			_jolt = 1.0
			_jolt_dir = dir
			_play_damage.call_deferred()
			return
		Juice.squash(rig, dir)
		state = State.DAMAGE

func _on_mob_health_no_health() -> void:
	if state != State.DEATH:
		Sounds.play("Гриб_гибель", global_position)
		rig.capped(false, Juice.away_from_hero(global_position))
		Juice.spray(global_position + Vector2(0, -45), Spray.SPORES, 40, Vector2.UP)
		Juice.kill(global_position, 1.2)
		var gas_in := GAS_TIME - _state_time if _swelling() else -1.0
		state = State.DEATH
		if gas_in >= 0.0:
			_burst(gas_in)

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
	if state not in [State.DAMAGE, State.DEATH, State.GAS, State.GROW, State.HIDE]:
		state = State.RETURN

# Первый и второй удары серии: за ними может прийти следующий. Третий отбрасывает сразу
func _combo_goes_on() -> bool:
	var p = Signals.player
	return is_instance_valid(p) and p.state in [p.ATTACK, p.ATTACK1]

func _hero_swings() -> bool:
	var p = Signals.player
	return is_instance_valid(p) and p.state in [p.ATTACK, p.ATTACK1, p.ATTACK2, p.ROUND]

func damage_animation():
	var dir := _dir_to_player()
	velocity.x = -dir * rebound  # отскок в противоположную от игрока сторону
	
	var tween = get_tree().create_tween()
	tween.tween_property(self, "velocity:x", 0.0, 0.4)
