class_name Crow
extends Node2D
## Ворона Бабы-яги. Сидит на коряге и косится на Лукьяна; подошёл — каркает и через секунду кидается за шляпой.
## Спасают палка, корзина и подкат. Унесла — возвращается на свою корягу, сидит в шляпе и дразнит.
## Стукнул пару раз по коряге — шляпа и монеты сыплются. Нет шляпы — просто клюёт. Когда и сколько их, решает swamp.gd.

signal stole                   # шляпа в лапах
signal beaten                  # сбили

enum Step { COME, SIT, WARN, DIVE, BACK, TUMBLE, LEAVE, TAUNT }

const SEES := 330.0            # ближе — каркает
const WARN_TIME := 1.0
const DIVE_SPEED := 400.0
const SWAT := 95.0             # с такого расстояния её сбивает взмах палкой навстречу
const GRAB := 44.0             # промахнулась мимо головы дальше — летит ни с чем
const HITS := 2                # столько ударов держится на ветке
const TEASE := 4.5             # раз в столько каркает, сидя в шляпе
const REST := Vector2(4.0, 7.0)   # отдых на коряге между нападениями
const FEATHERS := {"shape": Spray.SHARD, "colors": [Color(0.16, 0.16, 0.19), Color(0.1, 0.1, 0.12), Color(0.42, 0.45, 0.54)],
	"speed": [40.0, 200.0], "spread": 1.4, "size": [2.5, 5.0], "life": [0.7, 1.5], "gravity": 130.0, "drag": 2.4, "glow": false}

var peck: int = 9              ## Урон клюва, если шляпы уже нет
var game: Node                 # swamp.gd
var snag: Snag
var step: Step = Step.COME
var has_hat: bool = false
var rig := CrowRig.new()
var _time: float = 0.0
var _rest: float = 1.5
var _from: Vector2
var _to: Vector2
var _flight: float = 1.0       # сколько длится перелёт
var _speed := Vector2.ZERO
var _hits: int = 0

func _init() -> void:
	Tuning.apply(self, "crow")

func _ready() -> void:
	add_to_group("crows")
	z_index = -1
	add_child(rig)
	position = nest() + Vector2([-1.0, 1.0].pick_random() * 420.0, -560.0)
	_fly_to(nest(), Step.COME, 1.6)
	WaterShade.under.call_deferred(self, preload("res://Assets/Enemy/Crow/shadow.png"), 105.0, game.border, func(): return rig.flying, func(): return rig.facing)

# Куда возвращается
func nest() -> Vector2:
	return snag.perch()

func middle() -> Vector2:
	return global_position + CrowRig.MIDDLE * CrowRig.SIZE

## Не нападать столько секунд
func hold(seconds: float) -> void:
	_rest = maxf(_rest, seconds)

func busy() -> bool:
	return has_hat or step in [Step.WARN, Step.DIVE]

func _next(new_step: Step) -> void:
	step = new_step
	_time = 0.0
	rig.flying = step not in [Step.SIT, Step.WARN]
	rig.cawing = step == Step.WARN
	z_index = -1 if step in [Step.SIT, Step.WARN, Step.COME] else 6

func _physics_process(delta: float) -> void:
	_time += delta
	var hero = Signals.player
	if not is_instance_valid(hero):
		return
	rig.look_at_spot = hero.global_position
	rig.with_hat = has_hat
	match step:
		Step.COME, Step.BACK: _travel()
		Step.SIT: _sit(hero, delta)
		Step.WARN: _warn(hero)
		Step.DIVE: _dive(hero)
		Step.TAUNT: _swoop(hero)
		Step.TUMBLE: _tumble(delta)
		Step.LEAVE: _leave(delta)

# ─── На коряге ───────────────────────────────────────────────────────────────

func _sit(hero: Node2D, delta: float) -> void:
	rig.facing = signf(hero.global_position.x - global_position.x)
	global_position = nest()   # коряга шатается — и она с ней
	if has_hat:
		var beat := fmod(_time, TEASE)
		rig.cawing = beat > TEASE - 0.8
		if beat >= TEASE - 0.8 and beat - delta < TEASE - 0.8:
			Sounds.play("Ворона_1", global_position, 0.05, 1.12)
		return
	_rest -= delta
	if _rest > 0.0 or absf(hero.global_position.x - global_position.x) > SEES or not _dares(hero):
		return
	_caw()

func _caw() -> void:
	Sounds.play(["Ворона_1", "Ворона_2"].pick_random(), global_position, 0.04)
	Juice.squash(rig, 0.0, 0.12)
	_next(Step.WARN)

# По одной за раз, и не когда герою и так не пошевелиться
func _dares(hero: Node2D) -> bool:
	if game.cutscene or not hero.alive or hero.held_left > 0.0 or hero.dazed_left > 0.0 or not _reaches(hero):
		return false
	return not get_tree().get_nodes_in_group("crows").any(func(crow): return crow != self and crow.busy())

# В лес с болота не летает
func _reaches(hero: Node2D) -> bool:
	return hero.global_position.x >= game.border + 60.0

func _warn(hero: Node2D) -> void:
	rig.facing = signf(hero.global_position.x - global_position.x)
	if _time < WARN_TIME:
		return
	if not hero.alive or game.cutscene:
		_rest = REST.x
		_next(Step.SIT)
		return
	_feathers(4)
	_from = global_position
	_to = hero.rig.hat_at()
	_flight = clampf(_from.distance_to(_to) / DIVE_SPEED, 0.65, 0.95)
	_next(Step.DIVE)

# ─── Бросок ──────────────────────────────────────────────────────────────────

func _dive(hero: Node2D) -> void:
	var k := minf(_time / _flight, 1.0)
	if k < 0.75:                   # дальше уже не свернёт: можно отскочить
		_to = hero.rig.hat_at()
	rig.glide = smoothstep(0.1, 0.4, k)
	_arc(k * k * (1.6 - 0.6 * k), 45.0)
	if _swatted(hero) or k < 1.0:
		return
	rig.glide = 0.0
	if not hero.alive or global_position.distance_to(hero.rig.hat_at()) > GRAB or hero.state == hero.SLIDE:
		_go_back()
	elif hero.state == hero.BLOCK:
		Sounds.play("Корзина", global_position)
		Juice.block(hero.global_position, -rig.facing)
		_feathers(8)
		_go_back()
	elif hero.hat:
		has_hat = true
		hero.put_hat(false)
		Juice.shake(0.3)
		Juice.squash(hero.rig, rig.facing, 0.16)
		Sounds.play("Палка_взмах_1", global_position, 0.05, 1.3)
		_feathers(5)
		_go_back()
		stole.emit()
	else:
		hero.take_damage(roundi(peck * Global.difficulty), global_position.x)
		_go_back()

# Палка достала её на лету
func _swatted(hero: Node2D) -> bool:
	var gap: float = global_position.x - hero.global_position.x
	if hero.disable_hit_box.disabled or global_position.distance_to(hero.rig.hat_at()) > SWAT or (gap > 12.0 if hero.anim.flip_h else gap < -12.0):
		return false
	Juice.sword_hit(middle(), -rig.facing, 1)
	take_damage(1)
	return true

# Пролетает и дразнится только та, что у лавки
func _swoop(_hero: Node2D) -> void:
	pass

func _go_back() -> void:
	_fly_to(nest(), Step.BACK, clampf(global_position.distance_to(nest()) / 300.0, 0.7, 4.0))

func _fly_to(spot: Vector2, by: Step, time: float) -> void:
	_from = global_position if is_inside_tree() else position
	_to = spot
	_flight = time
	_next(by)

# Перелёт на своё место
func _travel() -> void:
	_to = nest()
	var k := minf(_time / _flight, 1.0)
	_arc(smoothstep(0.0, 1.0, k), 90.0 if step == Step.BACK else -40.0)
	if k == 1.0:
		_rest = maxf(_rest, randf_range(REST.x, REST.y)) if step == Step.BACK else 1.0
		rig.tilt = 0.0
		_next(Step.SIT)

# Дуга от _from до _to: сначала вверх, потом вниз
func _arc(k: float, hop: float) -> void:
	var before := global_position
	var bend := Vector2(lerpf(_from.x, _to.x, 0.4), minf(_from.y, _to.y) - hop)
	global_position = _from.lerp(bend, k).lerp(bend.lerp(_to, k), k)
	_lean(global_position - before)

func _lean(way: Vector2) -> void:
	if absf(way.x) > 0.3:
		rig.facing = signf(way.x)
	rig.tilt = lerpf(rig.tilt, clampf(way.y / maxf(absf(way.x), 1.5) * 0.5, -0.5, 0.7), 0.2)

func leave() -> void:
	if step in [Step.LEAVE, Step.TUMBLE]:
		return
	_speed = Vector2(rig.facing * 260.0, -60.0)
	_next(Step.LEAVE)

func _leave(delta: float) -> void:
	_speed = _speed.move_toward(Vector2(signf(_speed.x) * 380.0, -240.0), 500.0 * delta)
	global_position += _speed * delta
	_lean(_speed)
	if global_position.y < -160.0:
		queue_free()

# ─── Удар по ней ─────────────────────────────────────────────────────────────

# На подлёте хватает одного удара, на ветке — двух
func take_damage(_amount: int) -> void:
	if step in [Step.TUMBLE, Step.LEAVE]:
		return
	if step in [Step.SIT, Step.WARN]:
		_hits += 1
		if _hits < HITS:
			snag.shake(Juice.away_from_hero(global_position))
			Juice.flash(rig)
			_feathers(7)
			Sounds.play("Ворона_ранена", global_position, 0.05, 1.15)
			return
	var away := Juice.away_from_hero(global_position)
	Juice.flash(rig)
	Juice.squash(rig, away)
	_feathers(18)
	Sounds.play("Ворона_ранена", global_position, 0.05)
	Gold.spawn.call_deferred(get_parent(), middle(), Balance.CROW_GOLD * Gold.plenty, 90.0, 260.0)
	if has_hat:
		has_hat = false
		LostHat.toss.call_deferred(get_parent(), global_position)
	_speed = Vector2(away * 170.0, -190.0)
	_next(Step.TUMBLE)
	beaten.emit()

# Кувыркается, у самой воды спохватывается и удирает
func _tumble(delta: float) -> void:
	_speed.y += 620.0 * delta
	global_position += _speed * delta
	rig.facing = signf(_speed.x)
	rig.tilt = _time * 11.0
	if _time > 0.65 or global_position.y > Gib.GROUND - 24.0:
		rig.tilt = 0.0
		_speed = Vector2(signf(_speed.x) * 300.0, -120.0)
		_next(Step.LEAVE)

func _feathers(count: int) -> void:
	Juice.spray(middle(), FEATHERS, count, Vector2.UP)

func _exit_tree() -> void:
	if is_instance_valid(snag) and snag.bird == self:
		snag.bird = null
