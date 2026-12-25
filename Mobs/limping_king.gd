class_name LimpingKing
extends SkeletonKing
## Хромой Король второго уровня: в прошлый раз ему досталось. Ходит медленно, опирается на бадик и им же отмахивается.
## Отмахнулся — остался без опоры и припал на колено: тут его и бить. Пока стоит, удары приходятся в бадик.
## Кто забежал за спину, к тому он поворачивается не сразу. Иногда стучит бадиком в землю — встают скелеты.
## На половине здоровья впадает в ярость: идёт быстрее и бьёт два раза подряд.

enum Move { COME, WALK, TURN, SWING, KNEEL, RISE, KNOCK, FALL }

const KNOCK_EVERY := 0.42      # стук бадиком
const KNOCKS := 3
const COME_TIME := 1.3         # выбирается из обломков
const TURN_TIME := 0.45
const RISE_TIME := 0.5
const HIT_LENGTH := 0.12
const RAGE_SWING := 0.28       # второй удар в ярости начинается не с начала замаха
const HERO_STOP := 92.0        # отсюда бадик достаёт героя, а палка — Короля
const SHOP_STOP := 135.0
const FEET := 92.0             # от середины тела до земли

var guard: float = 0.35        ## Какая доля удара проходит, пока он стоит на ногах
var kneel_time: float = 2.0    ## Сколько стоит на колене (в ярости меньше)

var move: Move = Move.COME
var look := LimpingKingRig.new()
var kneeling: bool = false
var dazed_left: float = 0.0    # кружочки над головой, пока на колене (Player/dazed.gd)
var _move_time: float = 0.0
var _swings: int = 0
var _swing_from: float = 0.0   # с какого места замаха начал
var _knocks: int = 0
var _hit: bool = false

# Числа первого Короля ему не подходят, даже поправленные в админской панели
func _init() -> void:
	king_health = 1000
	walk_speed = 46.0
	damage = 28
	shop_hit = 30
	chase_range = 600.0
	summon_min = 13.0
	summon_max = 19.0
	summon_count = 3
	gold_reward = 80
	diamond_reward = 12
	Tuning.apply(self, "lame")

func _build_body() -> void:
	super._build_body()
	rig.visible = false
	rig.set_process(false)
	$SmokeSprite.visible = false
	var stand := Node2D.new()   # сам рисунок остаётся в нуле: его дёргает Juice.squash
	stand.position.y = FEET
	stand.add_child(look)
	add_child(stand)
	move_child(stand, sprite.get_index())
	look.stepped.connect(_on_step)
	var hit := RectangleShape2D.new()
	hit.size = Vector2(120.0, 110.0)
	hit_shape.shape = hit

func _on_step(stick: bool) -> void:
	var hero = Signals.player
	if not is_instance_valid(hero) or absf(hero.global_position.x - global_position.x) > StepSounds.NEAR:
		return
	if stick:
		Sounds.play("Глухой_удар", global_position, 0.08, 1.7)
		Juice.spray(_ground() + Vector2(direction * 45.0, 0.0), Spray.DUST, 3, Vector2.UP)
	else:
		Sounds.play("Шаг_Король", global_position, 0.1)

# Общие для Королей состояния ему не нужны: у него свои
func _enter(_new_state: State) -> void:
	_flip(1 if _pick_target_x() > global_position.x else -1)
	_start(Move.COME)

func _start(new_move: Move) -> void:
	move = new_move
	_move_time = 0.0
	_hit = false
	velocity.x = 0.0
	kneeling = move == Move.KNEEL
	hit_shape.set_deferred("disabled", true)
	match move:
		Move.COME:
			look.take(LimpingKingRig.Pose.KNEEL, 0.01)
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
			Juice.spray(_ground(), Spray.DUST, 40, Vector2.UP)
			Juice.spray(_ground(), Spray.WOOD, 24, Vector2.UP)
			Juice.shake_at(_ground(), 0.6)
		Move.SWING:
			_swing_from = 0.0
			look.take(LimpingKingRig.Pose.SWING, 0.12)
			Sounds.play("Король_удар", global_position, 0.05, 1.1)
		Move.KNEEL:
			_swings = 0
			dazed_left = kneel_time * (0.8 if raging else 1.0)
			look.take(LimpingKingRig.Pose.KNEEL, 0.28)
			Dazed.on(self, Vector2(26.0 * direction, -62.0))
			Juice.spray(_ground(), Spray.DUST, 12, Vector2.UP)
			Sounds.play("Глухой_удар", global_position, 0.05, 0.9)
		Move.RISE:
			look.take(LimpingKingRig.Pose.STAND, RISE_TIME)
		Move.KNOCK:
			_knocks = 0
			look.take(LimpingKingRig.Pose.KNOCK, 0.15)
			Juice.ground(GroundFx.RUNES, _ground(), 200.0, Juice.GRAVE, KNOCK_EVERY * KNOCKS + 0.6)
		_:
			look.take(LimpingKingRig.Pose.STAND, 0.25)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if position.y > FALL_LIMIT_Y:
		position.y = FLOOR_Y
		velocity.y = 0.0
	_move_time += delta
	match move:
		Move.COME:
			if _move_time >= COME_TIME:
				_start(Move.RISE)
		Move.WALK:  _go()
		Move.TURN:
			if _move_time >= TURN_TIME:
				_flip(-direction)
				_start(Move.WALK)
		Move.SWING: _strike()
		Move.KNEEL:
			dazed_left -= delta
			if dazed_left <= 0.0:
				_start(Move.RISE)
		Move.RISE:
			if _move_time >= RISE_TIME:
				_start(Move.WALK)
		Move.KNOCK: _knock()
	if alive:
		_summon_left -= delta
	look.pace = velocity.x
	move_and_slide()
	_place_eyes()

func _go() -> void:
	if _summon_left <= 0.0:
		_summon_left = randf_range(summon_min, summon_max)
		_start(Move.KNOCK)
		return
	var dx := _pick_target_x() - global_position.x
	if dx * direction < 0.0:
		_start(Move.TURN)
		return
	if absf(dx) <= (HERO_STOP if _target_is_hero else SHOP_STOP):
		_start(Move.SWING)
		return
	velocity.x = direction * walk_speed * (1.45 if raging else 1.0)

func _strike() -> void:
	var t := _swing_from + _move_time
	if not _hit and t >= LimpingKingRig.STRIKE:
		_hit = true
		hit_shape.set_deferred("disabled", false)  # дальше — _on_hit_box_area_entered
		_bang(Vector2(global_position.x + direction * 118.0, Gib.GROUND - 4.0))
		if not _target_is_hero and Signals.shop:
			Signals.shop.take_hit(shop_hit, global_position.x, true)
	elif t >= LimpingKingRig.STRIKE + HIT_LENGTH and not hit_shape.disabled:
		hit_shape.set_deferred("disabled", true)
	if t < LimpingKingRig.STRIKE + 0.24:
		return
	_swings += 1
	if raging and _swings < 2:
		_start(Move.SWING)
		_swing_from = RAGE_SWING
		look.pose_time = RAGE_SWING
	else:
		_start(Move.KNEEL)

func _bang(ground: Vector2) -> void:
	Juice.shake_at(ground, 0.4)
	Juice.spray(ground, Spray.DUST, 16, Vector2.UP)
	Juice.spray(ground, Spray.STONES, 8, Vector2.UP)
	Sounds.play("Гул_удара", ground, 0.05, 1.1)

# Тук, тук, тук — и вокруг встают мёртвые
func _knock() -> void:
	if _knocks < KNOCKS and _move_time >= KNOCK_EVERY * (_knocks + 1):
		_knocks += 1
		var ground := _ground() + Vector2(direction * 45.0, 0.0)
		Sounds.play("Глухой_удар", ground, 0.03, 1.15)
		Juice.spray(ground, Spray.SOULS, 8, Vector2.UP)
		Juice.ground(GroundFx.WAVE, ground, 60.0 + 40.0 * _knocks, Juice.GRAVE, 0.4)
		Juice.shake_at(ground, 0.2)
		if _knocks == KNOCKS:
			Sounds.play("Из_могилы", ground)
			summon_requested.emit(summon_count + (1 if raging else 0), global_position)
	if _move_time >= KNOCK_EVERY * KNOCKS + 0.35:
		_start(Move.WALK)

# Настоящие огни светят из нарисованных глаз: один горит, другой еле тлеет
func _place_eyes() -> void:
	$Light/PointLight2D2.global_position = look.eye_at()
	$Light/PointLight2D3.visible = false

func _flip(d: int) -> void:
	super._flip(d)
	look.facing = d
	hit_shape.position = Vector2(d * 78.0, 38.0)

## Пока стоит — подставляет бадик, на колене получает сполна
func take_damage(amount: int) -> void:
	if not alive:
		return
	if kneeling or move == Move.COME:
		take_magic(amount)
		return
	var hand := global_position + Vector2(direction * 40.0, -5.0)
	Juice.spray(hand, Spray.WOOD, 6, Vector2(-direction, -0.6))
	Juice.glint(hand, 22.0, Color(1.0, 0.9, 0.6))
	_lose(maxi(roundi(amount * guard), 1))

## Лазер и молнию палкой не отобьёшь
func take_magic(amount: int) -> void:
	if not alive:
		return
	Juice.squash(look, Juice.away_from_hero(global_position), 0.08)
	_hop_crown()
	_lose(amount)

func _lose(amount: int) -> void:
	health = maxi(health - amount, 0)
	Juice.number(global_position + Vector2(0, -110), amount)
	Juice.spray(global_position, Spray.BONES, 6, Vector2(Juice.away_from_hero(global_position), -0.8))
	Signals.boss_health_changed.emit(health, king_health)
	if health == 0:
		_die()
		return
	Juice.flash(look)
	if not raging and health <= king_health / 2.0:
		raging = true
		Sounds.ui("Король_рёв")
		Juice.slow(0.25, 0.5)
		Juice.explosion(global_position, 0.7, Color(1.0, 0.3, 0.15))
		create_tween().tween_property(look, "modulate", Color(1.35, 0.8, 0.72), 0.4)

func _check_rage() -> void:
	raging = health <= king_health / 2.0

func _hop_crown() -> void:
	var tween := look.create_tween()
	tween.tween_property(look, "crown_hop", 26.0, 0.1).set_ease(Tween.EASE_OUT)
	tween.tween_property(look, "crown_hop", 0.0, 0.22).set_ease(Tween.EASE_IN)

func _die() -> void:
	alive = false
	kneeling = false
	dazed_left = 0.0
	move = Move.FALL
	velocity.x = 0.0
	hurt_shape.set_deferred("disabled", true)
	hit_shape.set_deferred("disabled", true)
	lights.visible = false
	Sounds.play("Король_гибель", global_position, 0.0)
	get_tree().call_group("hunters", "crumble")  # свита держалась на его колдовстве
	look.shatter(Juice.away_from_hero(global_position), 1.4)
	Juice.slow(0.15, 1.2)
	Juice.explosion(global_position, 1.0, Color(1.0, 0.8, 0.35))
	Juice.spray(global_position, Spray.BONES, 50, Vector2.UP)
	Juice.kill(global_position, 3.0)
	await get_tree().create_timer(1.2, false).timeout
	Gold.spawn(get_parent(), global_position, gold_reward * Gold.plenty, 250.0, 600.0)
	Diamond.spawn(get_parent(), global_position, diamond_reward, 200.0, 600.0)
	died.emit()
	queue_free()
