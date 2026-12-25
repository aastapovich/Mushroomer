class_name Yaga
extends Node2D
## Баба-яга, второй босс болота. Кружит над героем в ступе и бросает склянки, потом проносится у самой земли
## с помелом наперевес и на миг повисает низко: тут её достаёт палка. Шары сами летят к ней вверх, молния бьёт всегда.
## На половине здоровья ступа разбивается. Пешком она хлопает помелом и зовёт кикимор. Побитая удирает верхом на помеле.
## Пешком ещё свистит избушке: та встаёт и идёт к ней. Дошла — Яга подкрепилась. Побили, пока свистит, — свисток смолк.
## prank — не бой, а шалость: один раз пролетает низко и задевает помелом, насмерть не бьёт. Когда выпускать, решает swamp.gd.

signal called(from: Vector2)   # зовёт подмогу
signal beaten                  # удрала
signal whistled                # свистит избушке
signal hushed                  # свист оборвали или надоело

enum Move { COME, HOVER, AIM, DIVE, LOW, CRASH, DAZED, WALK, WHACK, REST, CALL, TOSS, FLEE, PASS, WHISTLE }

const HIGH := 218.0            # на столько ступа выше земли, пока кружит
const LOW_FLY := 14.0
const CIRCLE := 250.0          # в стороны от героя
const DIVE_FROM := 430.0
const DIVE_SPEED := 560.0
const LOW_TIME := 1.7          # столько висит низко после налёта
const AIM_TIME := 0.75
const SWEEP_FROM := 195.0      # с такого расстояния до героя начинает взмах в налёте
const DAZE_TIME := 2.6
const REACH := 118.0           # докуда достаёт помелом стоя
const EDGE := 5450.0
const WHISTLE_TIME := 16.0     # дольше не свистит: дыхания не хватит
const WHISTLE_EACH := 2.6      # раз в сколько секунд новая трель
const PUSH_REACH := 190.0      # первая трель отшвыривает тех, кто рядом

var full_health: int = 1000
var broom_hit: int = 24        ## Урон помела
var burn: int = 20             ## Урон огненной склянки
var walk_speed: float = 74.0
var throw_every := Vector2(1.9, 2.9)
var dive_every := Vector2(8.0, 11.0)
var call_every := Vector2(10.0, 14.0)
var whistle_every := Vector2(18.0, 24.0)
var whistle_breath: int = 80   ## Сколько урона обрывает свист
var soup: int = 150            ## Сколько здоровья прибавляет избушка
var can_whistle: Callable      # слышит ли её избушка (swamp.gd)
var gold_reward: int = 120
var diamond_reward: int = 15

var prank: bool = false
var health: int = 0
var alive: bool = true
var move: Move = Move.COME
var look := YagaRig.new()
var direction: float = -1.0
var dazed_left: float = 0.0    # кружочки над головой (Player/dazed.gd)
var _time: float = 0.0         # сколько длится ход
var _fly_time: float = 0.0
var _throw_left: float = 2.5
var _dive_left: float = 9.0
var _call_left: float = 4.0
var _whistle_left: float = 6.0
var _breath: int = 0
var _trill: float = 0.0
var _thrown: bool = true       # склянка уже вылетела
var _hit: bool = false
var _swung: bool = false       # помело уже пошло вниз
var _high: float = 700.0       # высота ступы над землёй
var _speed := Vector2.ZERO
var _smoke: float = 0.0
var _stand := Node2D.new()     # сам рисунок остаётся в нуле: его дёргает Juice.squash
var _hurt_shape := CollisionShape2D.new()
var _light := PointLight2D.new()

func _init() -> void:
	Tuning.apply(self, "yaga")

func _ready() -> void:
	if health == 0:
		health = full_health
	if not prank:
		add_to_group("bosses")
		add_to_group("flyers")
	z_index = -1                   # позади героя: его всегда видно
	position.y = Gib.GROUND - _high
	_stand.position.y = 14.0   # подошвы на одной линии с башмаками героя
	_stand.add_child(look)
	add_child(_stand)
	_light.texture = GasCloud.soft_circle()
	_light.texture_scale = 5.0
	_light.color = Color(1.0, 0.75, 0.5)
	_light.energy = 0.55
	_light.position = Vector2(0, -90)
	add_child(_light)
	_build_hurt_box()
	Sounds.play("Яга_смех", global_position, 0.0)
	if prank:
		_start(Move.PASS)

# Палка и шар ищут цель тремя уровнями выше HurtBox
func _build_hurt_box() -> void:
	var attack := Node2D.new()
	var damage_box := Node2D.new()
	var hurt := Area2D.new()
	hurt.collision_layer = 64
	hurt.collision_mask = 0
	_hurt_shape.shape = CapsuleShape2D.new()
	_hurt_shape.shape.radius = 38.0
	_hurt_shape.shape.height = 180.0
	_hurt_shape.position = Vector2(0, -88)
	_hurt_shape.disabled = prank
	hurt.add_child(_hurt_shape)
	damage_box.add_child(hurt)
	attack.add_child(damage_box)
	add_child(attack)

func _start(new_move: Move) -> void:
	move = new_move
	_time = 0.0
	_hit = false
	_swung = false
	look.pace = 0.0
	match move:
		Move.AIM:
			look.take(YagaRig.Pose.DIVE, AIM_TIME * 0.8)
			Sounds.play("Яга_смех", global_position, 0.05, 1.12)
		Move.LOW, Move.HOVER:
			look.take(YagaRig.Pose.FLY, 0.4)
		Move.CRASH:
			look.take(YagaRig.Pose.FLY, 0.2)
			_speed = Vector2(0, -160.0)
		Move.DAZED:
			dazed_left = DAZE_TIME
			look.take(YagaRig.Pose.SIT, 0.12)
			Dazed.on(self, Vector2(10.0 * direction, -128.0))
		Move.WALK, Move.REST:
			look.take(YagaRig.Pose.STAND, 0.3)
		Move.WHACK:
			look.take(YagaRig.Pose.WHACK, 0.08)
			Sounds.play("Палка_достаёт", global_position, 0.05, 0.7)
		Move.CALL:
			look.take(YagaRig.Pose.CALL, 0.3)
			Sounds.play("Яга_смех", global_position, 0.05, 0.9)
			Juice.ground(GroundFx.RUNES, _ground(), 150.0, Juice.POISON, 1.3)
		Move.WHISTLE:
			look.hold_whistle()
			look.take(YagaRig.Pose.WHISTLE, 0.25)
			_breath = whistle_breath
			_trill = 0.3
		Move.TOSS:
			_grab_flask()
		Move.FLEE:
			look.take(YagaRig.Pose.RIDE, 0.35)
		Move.PASS:
			look.take(YagaRig.Pose.DIVE, 0.01)

func _physics_process(delta: float) -> void:
	_time += delta
	_fly_time += delta
	var hero = Signals.player
	if is_instance_valid(hero):
		match move:
			Move.COME, Move.HOVER: _hover(hero, delta)
			Move.AIM: _aim(hero, delta)
			Move.DIVE: _dive(hero, delta)
			Move.LOW: _hang(delta)
			Move.CRASH: _crash(delta)
			Move.DAZED:
				dazed_left -= delta
				if dazed_left <= 0.0:
					_start(Move.WALK)
			Move.WALK: _walk(hero, delta)
			Move.WHACK: _whack(hero)
			Move.REST:
				if _time > 1.0:
					_start(Move.WALK)
			Move.CALL:
				if _time > 1.3:
					called.emit(global_position)
					_start(Move.WALK)
			Move.TOSS:
				if _time > 1.0:
					_start(Move.WALK)
			Move.WHISTLE: _whistle(hero, delta)
			Move.FLEE: _flee(delta)
			Move.PASS: _pass(hero, delta)
	if not _thrown and look.pose_time >= YagaRig.THROW:
		_let_flask_go(hero)
	global_position.x = clampf(global_position.x, -EDGE, EDGE) if alive and not prank else global_position.x
	position.y = Gib.GROUND - _high
	look.facing = direction
	if look.in_mortar and _high > 4.0:
		_puff(delta)

func _ground() -> Vector2:
	return Vector2(global_position.x, Gib.GROUND - 3.0)

func _face_hero(hero: Node2D) -> void:
	var gap := hero.global_position.x - global_position.x
	if absf(gap) > 20.0:
		direction = signf(gap)

# Из-под ступы сыплются искры
func _puff(delta: float) -> void:
	_smoke -= delta
	if _smoke <= 0.0:
		_smoke = 0.07
		Juice.spray(global_position + Vector2(randf_range(-16, 16), 10), Spray.SOULS, 1, Vector2.DOWN, Color(0.6, 0.9, 0.5))

# ─── В ступе ─────────────────────────────────────────────────────────────────

func _hover(hero: Node2D, delta: float) -> void:
	var goal := Vector2(hero.global_position.x + sin(_fly_time * 0.85) * CIRCLE, HIGH + sin(_fly_time * 2.1) * 16.0)
	var before := global_position.x
	global_position.x = lerpf(global_position.x, goal.x, 1.0 - exp(-2.4 * delta))
	_high = lerpf(_high, goal.y, 1.0 - exp(-2.0 * delta))
	look.tilt = lerpf(look.tilt, clampf((global_position.x - before) / delta / 1400.0, -0.2, 0.2) * direction, 1.0 - exp(-4.0 * delta))
	_face_hero(hero)
	if move == Move.COME:
		if _time > 2.0:
			_start(Move.HOVER)
		return
	_throw_left -= delta
	_dive_left -= delta
	if not _thrown:
		return
	if _dive_left <= 0.0:
		_dive_left = randf_range(dive_every.x, dive_every.y)
		_start(Move.AIM)
	elif _throw_left <= 0.0:
		_throw_left = randf_range(throw_every.x, throw_every.y)
		_grab_flask()

var _kind: String = "poison"
var _last_kind: String = ""

func _grab_flask() -> void:
	_kind = YagaFlask.KINDS.filter(func(k): return k != _last_kind).pick_random()
	_last_kind = _kind
	_thrown = false
	look.hold_flask(_kind)
	look.take(YagaRig.Pose.THROW, 0.1)

# Бросает туда, где герой окажется: стоять и бежать прямо одинаково опасно
func _let_flask_go(hero: Node2D) -> void:
	_thrown = true
	if not alive or not is_instance_valid(hero):
		return
	var x: float = hero.global_position.x + hero.velocity.x * 0.7 + randf_range(-30.0, 30.0)
	YagaFlask.toss(get_parent(), look.hand_at(), x, _kind, burn)
	var after := get_tree().create_timer(0.4, false)
	after.timeout.connect(func():
		if move == Move.HOVER:
			look.take(YagaRig.Pose.FLY, 0.2))

# Отлетает в сторону и опускается: сейчас понесётся
func _aim(hero: Node2D, delta: float) -> void:
	var side := -1.0 if global_position.x < hero.global_position.x else 1.0
	direction = -side
	global_position.x = lerpf(global_position.x, hero.global_position.x + side * DIVE_FROM, 1.0 - exp(-5.0 * delta))
	_high = lerpf(_high, LOW_FLY, smoothstep(0.35, 1.0, _time / AIM_TIME) * minf(delta * 9.0, 1.0))
	look.tilt = lerpf(look.tilt, 0.10, delta * 5.0)
	if _time >= AIM_TIME:
		_start(Move.DIVE)

func _dive(hero: Node2D, delta: float) -> void:
	_high = lerpf(_high, LOW_FLY, 1.0 - exp(-9.0 * delta))
	look.tilt = lerpf(look.tilt, 0.16, delta * 6.0)
	global_position.x += direction * DIVE_SPEED * delta
	Juice.spray(_ground(), Spray.DUST, 1, Vector2(-direction, -0.5))
	_brush(hero, broom_hit)
	var past := (global_position.x - hero.global_position.x) * direction
	if past > 105.0 or _time > 2.0 or absf(global_position.x) >= EDGE:
		direction = -direction
		_start(Move.LOW)

# Помело занесено, перед героем идёт вниз и метёт перед ступой. Кто проскользнул — уцелел
func _brush(hero, damage: int) -> void:
	var gap: float = (hero.global_position.x - global_position.x) * direction
	if not _swung and gap < SWEEP_FROM:
		_swung = true
		look.sweep()
		Sounds.play("Палка_взмах_3", global_position, 0.05, 0.7)
	if _hit or gap < -20.0 or gap > 100.0 or _high > 70.0:
		return
	_hit = true
	hero.take_damage(damage, global_position.x, 380.0)

# Промчалась и отдувается у самой земли: палка достаёт
func _hang(delta: float) -> void:
	look.tilt = lerpf(look.tilt, sin(_time * 7.0) * 0.05, delta * 6.0)
	_high = lerpf(_high, LOW_FLY + 6.0 + sin(_time * 5.0) * 5.0, delta * 6.0)
	if _time >= LOW_TIME:
		_start(Move.HOVER)

func _crash(delta: float) -> void:
	_speed.y += 900.0 * delta
	_high -= _speed.y * delta
	look.tilt += delta * 5.0
	if _high > 0.0:
		return
	_high = 0.0
	look.tilt = 0.0
	remove_from_group("flyers")
	look.lose_mortar(Juice.away_from_hero(global_position))
	Juice.explosion(_ground() + Vector2(0, -30), 0.9, Color(0.6, 1.0, 0.4))
	Juice.spray(_ground(), Spray.WOOD, 40, Vector2.UP)
	Juice.shake_at(_ground(), 0.7)
	Sounds.play("Дом_ранен", global_position, 0.0, 1.2)
	Sounds.play("Яга_склянка", global_position)
	_stand_tall()
	_start(Move.DAZED)

## Загрузили бой со второй половины: ступы уже нет
func come_on_foot() -> void:
	_high = 0.0
	remove_from_group("flyers")
	look.drop_mortar()
	_stand_tall()
	_start(Move.WALK)

func _stand_tall() -> void:
	_hurt_shape.shape.height = 150.0
	_hurt_shape.position.y = -62.0

# ─── На своих двоих ──────────────────────────────────────────────────────────

func _walk(hero: Node2D, delta: float) -> void:
	_call_left -= delta
	_throw_left -= delta
	_whistle_left -= delta
	_face_hero(hero)
	var gap := absf(hero.global_position.x - global_position.x)
	if _whistle_left <= 0.0:
		_whistle_left = 3.0   # избушка не слышит — попробует чуть позже
		if can_whistle.is_valid() and can_whistle.call():
			_start(Move.WHISTLE)
			return
	if _call_left <= 0.0:
		_call_left = randf_range(call_every.x, call_every.y)
		_start(Move.CALL)
	elif gap < 92.0:
		_start(Move.WHACK)
	elif gap > 250.0 and _throw_left <= 0.0:
		_throw_left = randf_range(throw_every.x, throw_every.y) + 1.0
		_start(Move.TOSS)
	else:
		look.pace = walk_speed
		global_position.x += direction * walk_speed * delta

func _whack(hero: Node2D) -> void:
	if not _swung and _time >= YagaRig.SWING - 0.12:   # блеснуло на кончике: сейчас ударит
		_swung = true
		Juice.glint(look.broom_tip(), 20.0, Color(1.0, 0.85, 0.45))
		Sounds.play("Палка_взмах_2", global_position, 0.05, 0.8)
	if not _hit and _time >= YagaRig.WHACK:
		_hit = true
		var ground := Vector2(global_position.x + direction * 95.0, Gib.GROUND - 3.0)
		Juice.spray(ground, Spray.DUST, 16, Vector2.UP)
		Juice.shake_at(ground, 0.25)
		Sounds.play("Глухой_удар", ground, 0.05, 1.2)
		var gap := (hero.global_position.x - global_position.x) * direction
		if gap > -25.0 and gap < REACH:
			hero.take_damage(broom_hit, global_position.x, 420.0)
	if _time > YagaRig.WHACK + 0.35:
		_start(Move.REST)

# Стоит и свистит, пока избушка не придёт или пока не побьют
func _whistle(hero: Node2D, delta: float) -> void:
	_face_hero(hero)
	_trill -= delta
	if _trill <= 0.0:
		_trill = WHISTLE_EACH
		Sounds.play("Яга_свист", global_position, 0.04)
		Juice.ground(GroundFx.WAVE, _ground(), PUSH_REACH, Juice.POISON, 0.6)
		if not _hit:
			_hit = true
			whistled.emit()
			if absf(hero.global_position.x - global_position.x) < PUSH_REACH:
				hero.take_damage(broom_hit / 3, global_position.x, 560.0)
	if _time > WHISTLE_TIME:
		_hush(Move.REST)

func _hush(next: Move) -> void:
	_whistle_left = randf_range(whistle_every.x, whistle_every.y)
	hushed.emit()
	_start(next)

## Избушка дошла: Яга похлебала щей
func feed() -> void:
	if not alive:
		return
	health = mini(health + soup, floori(full_health / 2.0))
	Signals.boss_health_changed.emit(health, full_health)
	Juice.number(global_position + Vector2(0, -180), soup, Color(0.5, 1.0, 0.4))
	Juice.spray(global_position + Vector2(0, -60), Spray.SOULS, 24, Vector2.UP, Color(0.5, 1.0, 0.4))
	Sounds.play("Яга_смех", global_position, 0.0, 0.95)
	if move == Move.WHISTLE:
		_whistle_left = randf_range(whistle_every.x, whistle_every.y)
		_start(Move.REST)

# ─── Шалость ─────────────────────────────────────────────────────────────────

# Проносится мимо и задевает: последнее здоровье не отнимает
func _pass(hero: Node2D, delta: float) -> void:
	var gap := (hero.global_position.x - global_position.x) * direction
	var wanted := LOW_FLY if gap > -90.0 and gap < 420.0 else HIGH + 90.0
	_high = lerpf(_high, wanted, 1.0 - exp(-4.5 * delta))
	look.tilt = lerpf(look.tilt, 0.12, delta * 4.0)
	global_position.x += direction * DIVE_SPEED * 0.9 * delta
	if hero.health > 1:
		_brush(hero, mini(broom_hit / 2, hero.health - 1))
	if gap < -1100.0 or _time > 8.0:
		queue_free()

# ─── Удары по ней ────────────────────────────────────────────────────────────

func take_damage(amount: int) -> void:
	take_magic(amount)

## Лазер и молния
func take_magic(amount: int) -> void:
	if not alive or prank or move == Move.CRASH:
		return
	if look.in_mortar:   # ступа разбивается ровно на половине: одним ударом обе части боя не проскочить
		health = maxi(health - amount, floori(full_health / 2.0))
	else:
		health = maxi(health - amount, 0)
	var middle := global_position + Vector2(0, -90)
	Juice.number(middle + Vector2(0, -90), amount)
	Juice.spray(middle, Spray.WOOD if look.in_mortar else Spray.DUST, 8, Vector2(Juice.away_from_hero(global_position), -0.7))
	Juice.squash(look, Juice.away_from_hero(global_position), 0.08)
	Signals.boss_health_changed.emit(health, full_health)
	if health == 0:
		_give_up()
		return
	Juice.flash(look)
	if move == Move.WHISTLE:
		_breath -= amount
		if _breath <= 0:
			_hush(Move.DAZED)
			dazed_left = 1.5
	if look.in_mortar and health <= full_health / 2.0:
		_thrown = true
		Sounds.ui("Яга_смех")
		Juice.slow(0.3, 0.5)
		_start(Move.CRASH)

func _give_up() -> void:
	alive = false
	dazed_left = 0.0
	_thrown = true
	_hurt_shape.set_deferred("disabled", true)
	Juice.slow(0.2, 0.9)
	Juice.explosion(global_position + Vector2(0, -60), 0.8, Color(0.6, 1.0, 0.4))
	Sounds.ui("Яга_смех")
	Gold.spawn(get_parent(), global_position + Vector2(0, -40), gold_reward * Gold.plenty, 250.0, 600.0)
	Diamond.spawn(get_parent(), global_position + Vector2(0, -40), diamond_reward, 200.0, 600.0)
	_start(Move.FLEE)
	beaten.emit()

# Верхом на помеле — и за край неба
func _flee(delta: float) -> void:
	if _time < 0.35:
		return
	_speed.x = move_toward(_speed.x, 620.0, 700.0 * delta)
	global_position.x += direction * _speed.x * delta
	_high += (90.0 + _time * 170.0) * delta
	look.tilt = lerpf(look.tilt, -0.3, delta * 3.0)
	Juice.spray(look.broom_tip(), Spray.EMBERS, 1, Vector2(-direction, 0.3), Color(0.6, 1.0, 0.4))
	if _time > 5.0:
		queue_free()
