class_name Kikimora
extends Node2D
## Кикимора: выныривает из воды позади тропы, делает гадость и ныряет обратно.
## COINS — таскает монеты с тропы, LEGS — держит за ноги, POCKET — крадёт из кармана, CLAWS — дерётся (ночью).
## RAID — бежит к самой лавке, сгребает все монеты с земли и уносит в воду; всё унесённое потом носит с собой, пока не ударят.
## Убить её нельзя: удар выбивает всё украденное и ещё монету её собственную, и она удирает. Когда и какую выпускать, решает swamp.gd.

signal carried_off(gold: int)  # ушла под воду с добычей

enum Plan { COINS, LEGS, POCKET, CLAWS, RAID }
enum Step { RISE, HOP, WORK, FLEE, LEAVE, SINK, STAGGER }

const WATER_Y := 638.0         # выныривает у самых брёвен
const SUNK := 128.0            # на столько уходит под воду целиком
const WAIST := 52.0            # на столько погружена, когда держит за ноги
const RISE_TIME := 0.55
const HOP_TIME := 0.38
const HOP_HEIGHT := 46.0
const RUN := 215.0
const FLEE_RUN := 250.0        # с пустыми лапами не догнать
const FLEE_WAY := 230.0        # столько бежит, прежде чем прыгнуть в воду
const LOADED_RUN := 130.0      # с добычей тяжело: бегом герой догонит
const LOADED_WAY := 430.0
const GAP := 68.0              # лицом к лицу с героем: палка достаёт
const FEET := 16.0             # ступни на одной линии с башмаками героя
const DAZE := 1.5              # сколько герой стоит в ступоре
const PINCH_EVERY := 0.22      # раз в столько тянет монету
const STAGGERS := 3            # после стольких ударов больше не шатается, а удирает
const STAGGER_TIME := 0.45
const COIN_REACH := 420.0      # как далеко видит монеты
const COINS_MAX := 4           # больше четырёх в лапах не унести
const RAID_REACH := 620.0      # с такого расстояния от лавки сгребает
const RAID_LIMIT := 14.0
const RAID_ARM := 34.0         # берёт монеты на бегу, не наклоняясь к каждой
const PILE := 26               # больше монет разом не высыпается: лишнее — в их цене
const HOLD := 1.3              # сколько держит за ноги
const WORK_LIMIT := 5.0        # не вышло за это время — уходит
const SPLASH := {"shape": Spray.DOT, "colors": [Color(0.62, 0.82, 0.78, 0.8), Color(0.35, 0.58, 0.58, 0.8), Color(0.85, 0.95, 0.9, 0.8)],
	"speed": [60.0, 300.0], "spread": 0.9, "size": [1.5, 4.0], "life": [0.3, 0.8], "gravity": 900.0, "drag": 0.8, "glow": false}
const RIPPLE := Color(0.63, 0.81, 0.71)

var claws: int = 14            ## Урон когтей
var pinch: int = 6             ## Сколько отнимает, схватив за ноги
var pocket: int = 6            ## Сколько монет вытаскивает из кармана

var plan: Plan = Plan.COINS
var hits: int = 0              # сколько раз получила
var stash: int = 3             # на сколько ударов хватит своих монет
var border: float = 330.0      # левее — земля, воды нет
var loot: int = 0
var _raided: int = 0           # сколько собрала у лавки в этот раз
var _step: Step = Step.RISE
var _time: float = 0.0         # сколько длится шаг
var _side: float = 1.0         # куда бежит
var _strikes: int = 0
var _swing: float = -1.0       # замах когтями: сколько уже длится
var _holding: bool = false
var _robbing: bool = false
var _flying: Array = []        # монеты летят к ней: [откуда, сколько уже]
var _air := Node2D.new()       # летящие монеты поверх героя
var _fled: float = 0.0
var _rings: Array[float] = []
var _window := Control.new()   # всё, что ниже воды, обрезано
var _stand := Node2D.new()      # где стоит; сам рисунок остаётся в нуле: его дёргает Juice.squash
var _rig := KikimoraRig.new()
var _hurt_shape := CollisionShape2D.new()

func _init() -> void:
	Tuning.apply(self, "kikimora")

func _ready() -> void:
	add_to_group("kikimoras")
	position.y = Gib.GROUND
	z_index = -1                   # перед водой, позади героя
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.position = Vector2(-200, -300)
	_stand.add_child(_rig)
	_window.add_child(_stand)
	add_child(_window)
	_air.z_index = 13
	_air.draw.connect(_draw_flying)
	add_child(_air)
	_build_hurt_box()
	_face(_hero_side())
	_set_depth(SUNK)
	_splash(10)

# Палка и шар ищут цель тремя уровнями выше HurtBox — как у паучка
func _build_hurt_box() -> void:
	var attack := Node2D.new()
	var damage_box := Node2D.new()
	var hurt := Area2D.new()
	hurt.collision_layer = 64
	hurt.collision_mask = 0
	_hurt_shape.shape = CapsuleShape2D.new()
	_hurt_shape.shape.radius = 24.0
	_hurt_shape.shape.height = 100.0
	_hurt_shape.position = Vector2(0, -50)
	_hurt_shape.disabled = true
	hurt.add_child(_hurt_shape)
	damage_box.add_child(hurt)
	attack.add_child(damage_box)
	add_child(attack)

func _process(delta: float) -> void:
	_time += delta
	for i in _rings.size():
		_rings[i] += delta
	_rings = _rings.filter(func(age): return age < 1.2)
	_rig.pace = 0.0
	_rig.loot = loot
	match _step:
		Step.RISE: _rise()
		Step.HOP: _hop(delta)
		Step.WORK: _work(delta)
		Step.FLEE: _flee(delta)
		Step.LEAVE: _leave()
		Step.SINK: _sink()
		Step.STAGGER: _stagger(delta)
	for coin in _flying:
		coin[1] += delta / 0.3
	_flying = _flying.filter(func(coin): return coin[1] < 1.0)
	_air.queue_redraw()
	queue_redraw()

func _next(step: Step) -> void:
	_step = step
	_time = 0.0
	if plan == Plan.RAID:          # по земле бежит перед лавкой, а не за ней
		z_index = 0 if step in [Step.WORK, Step.FLEE, Step.STAGGER] else -1

# ─── Из воды и обратно ───────────────────────────────────────────────────────

func _rise() -> void:
	var k := minf(_time / RISE_TIME, 1.0)
	_set_depth(lerpf(SUNK, WAIST, k * k * (3.0 - 2.0 * k)))
	if k > 0.6:
		_hurt_shape.disabled = false
	if k == 1.0:
		if plan == Plan.LEGS:
			_next(Step.WORK)
		else:
			_splash(16)
			_next(Step.HOP)

# Прыжок на тропу: по дуге, ноги встают на брёвна
func _hop(_delta: float) -> void:
	var k := minf(_time / HOP_TIME, 1.0)
	_set_land(lerpf(WAIST + WATER_Y - Gib.GROUND - FEET, 0.0, k) - sin(k * PI) * HOP_HEIGHT)
	if k == 1.0:
		Juice.spray(global_position, SPLASH, 6, Vector2.UP)
		_next(Step.WORK)

func _leave() -> void:
	var k := minf(_time / HOP_TIME, 1.0)
	_set_land(lerpf(0.0, WAIST + WATER_Y - Gib.GROUND - FEET, k) - sin(k * PI) * HOP_HEIGHT)
	if k == 1.0:
		_splash(24)
		_next(Step.SINK)

func _sink() -> void:
	var k := minf(_time / 0.4, 1.0)
	_set_depth(lerpf(WAIST, SUNK, k))
	_hurt_shape.disabled = true
	if k == 1.0 and _rings.is_empty():
		if loot > 0:
			carried_off.emit(loot)
			loot = 0
		queue_free()

# В воде: на столько точек ушла вниз, остальное видно над поверхностью
func _set_depth(depth: float) -> void:
	var water := WATER_Y - Gib.GROUND
	_window.size = Vector2(400, 300.0 + water)
	_stand.position = -_window.position + Vector2(0, water + depth)
	_hurt_shape.position.y = water - 26.0

func _set_land(y: float) -> void:
	_window.size = Vector2(400, 340)
	_stand.position = -_window.position + Vector2(0, y + FEET)
	_hurt_shape.position.y = y + FEET - 50.0

# ─── Гадости ─────────────────────────────────────────────────────────────────

func _work(delta: float) -> void:
	var hero = Signals.player
	if not is_instance_valid(hero) or not hero.alive or _time > (RAID_LIMIT if plan == Plan.RAID else WORK_LIMIT):
		_escape()
		return
	match plan:
		Plan.COINS: _pick_coins(delta)
		Plan.LEGS: _hold_legs(hero, delta)
		Plan.POCKET: _pick_pocket(hero, delta)
		Plan.CLAWS: _claw(hero, delta)
		Plan.RAID: _raid(delta)

func _pick_coins(delta: float) -> void:
	var coin := nearest_coin(get_tree(), global_position.x, COIN_REACH)
	if coin == null or loot >= COINS_MAX or not _on_path(coin.global_position.x):
		_escape()
		return
	var gap := coin.global_position.x - global_position.x
	if absf(gap) < 16.0:
		loot += coin.value
		coin.gold_out()
		Sounds.play("Монета", global_position, 0.04, 0.8)
	else:
		_run(signf(gap), RUN, delta)

# Мимо героя — к лавке: сгребает всё, что лежит, и с мешком обратно к воде
func _raid(delta: float) -> void:
	_rig.reach = move_toward(_rig.reach, 0.0, delta * 4.0)
	var coins := coins_by_shop(get_tree())
	if coins.is_empty():
		if _raided > 0:
			Juice.number(global_position + Vector2(0, -130), -_raided, Color(1.0, 0.8, 0.3))
		_escape()
		return
	var best: Gold = null
	for coin in coins:
		var gap := absf(coin.global_position.x - global_position.x)
		if gap < RAID_ARM:
			loot += coin.value
			_raided += coin.value
			_flying.append([coin.global_position, 0.0])
			coin._gone = true
			coin.queue_free()
			_rig.reach = 0.8
			Sounds.play("Монета", global_position, 0.04, 0.8)
		elif best == null or gap < absf(best.global_position.x - global_position.x):
			best = coin
	if best:
		_run(signf(best.global_position.x - global_position.x), RUN, delta)

static func coins_by_shop(tree: SceneTree) -> Array:
	var shop: float = Signals.shop.global_position.x
	return tree.get_nodes_in_group("loot").filter(func(piece):
		return piece is Gold and not piece._gone and absf(piece.global_position.x - shop) < RAID_REACH)

static func nearest_coin(tree: SceneTree, x: float, within: float) -> Gold:
	var best: Gold = null
	for piece in tree.get_nodes_in_group("loot"):
		if piece is Gold and not piece._gone and absf(piece.global_position.x - x) < within:
			best = piece
			within = absf(piece.global_position.x - x)
	return best

# Герой не может идти, пока не ударит её, не проскользит или она не отпустит
func _hold_legs(hero: Node2D, delta: float) -> void:
	_face(_hero_side())
	_rig.reach = move_toward(_rig.reach, 1.0, delta * 7.0)
	if not _holding:
		if absf(hero.global_position.x - global_position.x) > 62.0 or hero.state == hero.SLIDE:
			_escape()  # промахнулась
		elif _rig.reach == 1.0:
			_holding = true
			_time = 0.0
			hero.held_left = HOLD
			hero.take_sting(roundi(pinch * Global.difficulty))
			Juice.squash(hero.rig, _side)
	elif _time > HOLD or hero.held_left <= 0.0:
		_escape()

# Встаёт лицом к лицу, герой впадает в ступор, и она таскает монеты по одной
func _pick_pocket(hero: Node2D, delta: float) -> void:
	_rig.reach = move_toward(_rig.reach, 1.0, delta * 3.0)
	var gap: float = hero.global_position.x - global_position.x
	if not _robbing:
		if absf(gap) > GAP + 4.0:
			_face(signf(gap))
			if not _run(_side, RUN, delta):
				_escape()
			return
		if hero.hud.balance("gold") <= 0 or not hero.daze(DAZE):  # корзина и подкат спасают
			_escape()
			return
		_robbing = true
		_time = 0.0
		_face(_hero_side())
	global_position.x = move_toward(global_position.x, hero.global_position.x - _side * GAP, RUN * delta)
	if _time > PINCH_EVERY * (loot + 1) and loot < pocket and hero.dazed_left > 0.0 and hero.hud.balance("gold") > 0:
		hero.hud.pay({"gold": 1})
		loot += 1
		_flying.append([hero.global_position + Vector2(0, 4), 0.0])
		Sounds.play("Монета", global_position, 0.04, 0.8 + loot * 0.05)
	_rig.reach = 0.75 + 0.25 * sin(_time / PINCH_EVERY * TAU)  # загребает лапами
	if hero.dazed_left <= 0.0:
		if loot > 0:
			Juice.number(hero.global_position + Vector2(0, -60), -loot, Color(1.0, 0.8, 0.3))
		_escape()

func _claw(hero: Node2D, delta: float) -> void:
	var gap: float = hero.global_position.x - global_position.x
	if _swing < 0.0:
		if absf(gap) > GAP:
			_face(signf(gap))
			if not _run(_side, RUN, delta):
				_escape()
			return
		_swing = 0.0
	_swing += delta
	_rig.wind = smoothstep(0.0, 0.3, _swing) * (1.0 - smoothstep(0.38, 0.46, _swing))
	_rig.reach = smoothstep(0.38, 0.46, _swing) * (1.0 - smoothstep(0.6, 0.8, _swing))
	if _swing >= 0.44 and _swing - delta < 0.44 and absf(gap) < GAP + 18.0:
		hero.take_damage(roundi(claws * Global.difficulty), global_position.x)
	if _swing > 0.95:
		_swing = -1.0
		_time = 0.0
		_strikes += 1
		if _strikes >= 3:
			_escape()

# ─── Бегство ─────────────────────────────────────────────────────────────────

func _escape() -> void:
	_holding = false
	_robbing = false
	_swing = -1.0
	_fled = 0.0
	_side = 1.0 if plan == Plan.RAID else -_hero_side()   # от лавки — только к воде
	if _step == Step.WORK and plan == Plan.LEGS:
		_splash(14)
		_next(Step.SINK)
	else:
		_next(Step.FLEE)

func _flee(delta: float) -> void:
	_rig.reach = move_toward(_rig.reach, 0.0, delta * 5.0)
	_rig.wind = 0.0
	_rig.hurt = move_toward(_rig.hurt, 0.0, delta * 4.0)
	var speed := LOADED_RUN if loot > 0 else FLEE_RUN
	if plan == Plan.RAID:
		if global_position.x < border + 200.0:
			_run(1.0, speed, delta)
			return
	elif _fled < (LOADED_WAY if loot > 0 else FLEE_WAY) and _run(_side, speed, delta):
		_fled += speed * delta
		return
	_next(Step.LEAVE)

# false — дальше бежать некуда: кончилась тропа
func _run(side: float, speed: float, delta: float) -> bool:
	var x := global_position.x + side * speed * delta
	if not _on_path(x):
		return false
	_face(side)
	global_position.x = x
	_rig.pace = speed
	return true

func _on_path(x: float) -> bool:
	return x > (-1200.0 if plan == Plan.RAID else border + 120.0) and x < 5500.0

func _hero_side() -> float:
	var hero = Signals.player
	return 1.0 if is_instance_valid(hero) and hero.global_position.x > global_position.x else -1.0

func _face(side: float) -> void:
	_side = side
	_rig.facing = side

# ─── Удар по ней ─────────────────────────────────────────────────────────────

# Убить её нельзя: от каждого удара из неё сыплются монеты
func take_damage(_amount: int) -> void:
	if _step in [Step.SINK, Step.LEAVE]:
		return
	hits += 1
	var away := Juice.away_from_hero(global_position)
	Juice.flash(_rig)
	Juice.squash(_rig, away)
	Juice.spray(global_position + Vector2(0, -55), Spray.GOO, 10, Vector2(away, -0.6))
	Sounds.play("Гриб_ранен", global_position, 0.06, 1.35)
	_rig.hurt = 1.0
	_let_go()
	_drop()
	if _step == Step.RISE or plan == Plan.LEGS:
		_splash(16)
		_next(Step.SINK)
	elif hits <= STAGGERS:
		_set_land(0.0)
		_next(Step.STAGGER)
	else:
		_escape()

# Отшатнулась: можно успеть ударить ещё раз
func _stagger(delta: float) -> void:
	_rig.reach = 0.0
	_rig.wind = 0.0
	var x := global_position.x + Juice.away_from_hero(global_position) * 40.0 * delta
	if _on_path(x):
		global_position.x = x
	if _time > STAGGER_TIME:
		if plan == Plan.CLAWS and hits < STAGGERS:
			_swing = -1.0
			_next(Step.WORK)  # ночью злее: лезет снова
		else:
			_escape()

func _let_go() -> void:
	if _holding and is_instance_valid(Signals.player):
		Signals.player.held_left = 0.0
	if _robbing and is_instance_valid(Signals.player):
		Signals.player.dazed_left = 0.0
	_holding = false
	_robbing = false

# Всё украденное — обратно на тропу, и немного своих
func _drop() -> void:
	if stash > 0:
		stash -= 1
		loot += Balance.SWAMP_KIKIMORA_GOLD
	if loot > 0:
		Gold.heap.call_deferred(get_parent(), global_position + Vector2(0, -60), loot, PILE, 90.0, 260.0 if loot < 12 else 400.0)
	loot = 0

func _exit_tree() -> void:
	_let_go()

# ─── Вода ────────────────────────────────────────────────────────────────────

func _splash(drops: int) -> void:
	_rings.append_array([0.0, -0.16, -0.32])
	Sounds.play("Кикимора_плеск", Vector2(global_position.x, WATER_Y))
	Juice.spray(Vector2(global_position.x, WATER_Y), SPLASH, drops, Vector2.UP)

func _draw() -> void:
	for age in _rings:
		if age > 0.0:
			var points := PackedVector2Array()
			for i in 33:
				points.append(Vector2(0, WATER_Y - Gib.GROUND) + Vector2.from_angle(i / 32.0 * TAU) * Vector2(14.0 + age * 70.0, (14.0 + age * 70.0) * 0.16))
			draw_polyline(points, Color(RIPPLE, 0.8 * (1.0 - age / 1.2)), 1.3, true)

func _draw_flying() -> void:
	for coin in _flying:
		var k: float = coin[1]
		var at: Vector2 = (coin[0] - global_position).lerp(Vector2(_side * 24.0, -48.0), k) + Vector2(0, -34.0 * sin(k * PI))
		_air.draw_circle(at, 6.5, Color(0.45, 0.27, 0.06))
		_air.draw_circle(at, 5.2, Color(1.0, 0.79, 0.24))
		_air.draw_circle(at + Vector2(-1.4, -1.6), 1.8, Color(1.0, 0.95, 0.7))
