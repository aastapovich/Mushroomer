class_name Juice
extends Node
## Сочность боя: стоп-кадр, тряска камеры, искры, осколки, цифры урона, серия ударов.
## Только вид и ощущения: урон, здоровье и деньги отсюда не меняются.
## Позвать из любого места: Juice.shake(0.4) или Juice.kill(global_position, 1.0)
## Сила тряски и вспышек — «Настройки → Бой», 0 выключает их совсем.

const SETTINGS := "user://settings.cfg"
const MAX_LEVEL := 10
const DEFAULT_LEVEL := 8

# Стоп-кадр: мир почти замирает на миг удара
const STOP_SCALE := 0.05
const STOP_BUDGET := 0.22        # сколько секунд стоп-кадров можно потратить подряд...
const STOP_REFILL := 0.3         # ...и сколько возвращается за секунду: толпа не превращает бой в слайды
# Тряска
const SHAKE_PIXELS := 22.0       # размах при полной силе
const SHAKE_FADE := 1.7          # сколько силы уходит за секунду
const KICK_FADE := 14.0          # как быстро камера возвращается после толчка
const HEARING := 900.0           # дальше этого расстояния чужой взрыв камеру не трясёт
# Удары серии: [тряска, толчок камеры, стоп-кадр, искр]
const STRIKES := [[0.22, 5.0, 0.045, 10], [0.28, 7.0, 0.055, 14], [0.5, 14.0, 0.11, 26]]
const SLASH_ANGLES := [0.5, -0.75, 0.15]

const OWN_MATERIAL := "own_material"  # настоящий материал части, пока она белая от удара

const GOLD := Color(1.0, 0.85, 0.4)
const MOON := Color(0.55, 0.9, 1.0)
const FIRE := Color(1.0, 0.5, 0.15)
const POISON := Color(0.4, 1.0, 0.3)
const GRAVE := Color(0.65, 0.35, 1.0)
const GHOST := Color(1.1, 0.8, 1.5)     # оттенок скелетов Короля: видно, что это не обычные

static var _self: Juice
static var view_drop: float = 0.0  # сценки опускают взгляд камеры, чтобы герой был над нижней чёрной полосой

var _level: int = DEFAULT_LEVEL
var _stop_left: float = 0.0
var _stop_budget: float = STOP_BUDGET
var _slow_left: float = 0.0
var _slow_scale: float = 1.0
var _slowed: bool = false
var _normal_scale: float = 1.0
var _trauma: float = 0.0         # сила тряски, 0..1
var _kick := Vector2.ZERO
var _time: float = 0.0
var _camera: Camera2D
var _overlay: BattleOverlay
var _flash_materials := {}

func _enter_tree() -> void:
	_self = self
	process_mode = Node.PROCESS_MODE_ALWAYS  # иначе пауза посреди стоп-кадра замедлила бы меню
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	_level = clampi(int(cfg.get_value("battle", "shake", DEFAULT_LEVEL)), 0, MAX_LEVEL)
	_overlay = BattleOverlay.new()
	add_child(_overlay)

func _exit_tree() -> void:
	if _slowed:
		Engine.time_scale = _normal_scale

func _process(delta: float) -> void:
	# Скорость времени меняется только здесь, поэтому настоящая длина кадра считается точно
	var real := delta / Engine.time_scale
	_time += real
	_update_time(real)
	_update_camera(real)

# ─── Готовые наборы: что происходит в бою ────────────────────────────────────

## Палка попала. step — который удар серии (0, 1, 2)
static func sword_hit(at: Vector2, dir: float, step: int) -> void:
	if _self == null:
		return
	var strike: Array = STRIKES[step]
	var finisher := step == STRIKES.size() - 1
	shake(strike[0])
	kick(Vector2(dir * strike[1], 0.0))
	stop(strike[2])
	Spray.burst(_stage(), at, Spray.SPARKS, strike[3], Vector2(dir, -0.25))
	Flare.add(_stage(), at, Flare.STAR, 34.0 + step * 14.0, GOLD)
	Flare.add(_stage(), at, Flare.SLASH, 60.0 + step * 26.0, Color.WHITE, SLASH_ANGLES[step] * dir)
	if finisher:
		Flare.add(_stage(), at, Flare.RING, 90.0, GOLD)
		Sounds.play("Гул_удара", at)
	# С каждым ударом серии звук выше
	var series := _self._overlay.add_hit()
	Sounds.play("Палка_попадание", at, 0.04, (0.85 if finisher else 1.0) + minf(series, 15.0) * 0.02)

## Враг погиб. size — 1.0 обычный, больше — крупнее
static func kill(at: Vector2, size: float = 1.0) -> void:
	shake_at(at, 0.3 * size)
	if near(at):
		stop(0.07)
	Flare.add(_stage(), at, Flare.RING, 70.0 * size, Color(1.0, 0.95, 0.8))
	Spray.burst(_stage(), at, Spray.DUST, int(8 * size), Vector2.UP)
	Sounds.play("Гул_удара", at, 0.08, 1.15)

## Героя ранили. life_lost — удар забрал жизнь
static func hero_hurt(at: Vector2, dir: float, amount: int, life_lost: bool) -> void:
	if _self == null:
		return
	var power := clampf(amount / 40.0, 0.35, 1.0)
	shake(0.35 + power * 0.4)
	kick(Vector2(dir * 16.0 * power, 0.0))
	stop(0.05 + power * 0.07)
	Spray.burst(_stage(), at, Spray.BLOOD, int(8 + power * 14), Vector2(dir, -0.5))
	number(at + Vector2(0, -45), amount, Color(1.0, 0.3, 0.25))
	Sounds.play("Гул_удара", at, 0.05, 0.85)
	_self._overlay.hurt(power)
	_self._overlay.break_series()
	if life_lost:
		slow(0.3, 0.5)
		Flare.add(_stage(), at, Flare.RING, 190.0, Color(1.0, 0.3, 0.25))

## Удар пришёлся в корзину. dir — куда она смотрит
static func block(at: Vector2, dir: float) -> void:
	shake(0.3)
	kick(Vector2(-dir * 8.0, 0.0))
	stop(0.06)
	var shield := at + Vector2(dir * 22.0, -12.0)
	Spray.burst(_stage(), shield, Spray.SPARKS, 18, Vector2(dir, -0.4))
	Flare.add(_stage(), shield, Flare.STAR, 46.0, MOON)
	Flare.add(_stage(), shield, Flare.RING, 60.0, MOON)

## Взрыв: бомба, шар, падение дома. power — 0..1
static func explosion(at: Vector2, power: float, color: Color = FIRE) -> void:
	shake_at(at, power)
	if near(at):
		stop(0.08 * power)
		screen_flash(color, 0.16 * power)
	Flare.add(_stage(), at, Flare.RING, 210.0 * power, color)
	Flare.add(_stage(), at, Flare.STAR, 120.0 * power, color.lightened(0.5))
	Spray.burst(_stage(), at, Spray.EMBERS, int(34 * power), Vector2.UP, color)
	Spray.burst(_stage(), at, Spray.DUST, int(14 * power), Vector2.UP)
	Sounds.play("Гул_удара", at, 0.05, 0.7)

# ─── Отдельные приёмы ────────────────────────────────────────────────────────

static func stop(time: float) -> void:
	if _self:
		time = minf(time, _self._stop_budget)
		if time > _self._stop_left and time > 0.015:
			_self._stop_budget -= time - _self._stop_left
			_self._stop_left = time

## Замедление для больших событий: scale — скорость мира, time — сколько настоящих секунд
static func slow(scale: float, time: float) -> void:
	if _self:
		_self._slow_scale = scale
		_self._slow_left = maxf(_self._slow_left, time)

static func shake(power: float) -> void:
	if _self:
		_self._trauma = minf(_self._trauma + power * (1.0 - _self._trauma * 0.5), 1.0)

## Тряска от события на карте: чем дальше герой, тем слабее
static func shake_at(at: Vector2, power: float) -> void:
	shake(power * clampf(1.0 - _distance(at) / HEARING, 0.0, 1.0))

## Короткий толчок камеры в сторону удара
static func kick(push: Vector2) -> void:
	if _self:
		_self._kick = (_self._kick + push).limit_length(24.0)

static func screen_flash(color: Color, alpha: float) -> void:
	if _self:
		_self._overlay.flash(color, alpha * strength())

## Событие рядом с героем — он его видит
static func near(at: Vector2) -> bool:
	return _distance(at) < 700.0

static func number(at: Vector2, amount: int, color: Color = Color.TRANSPARENT) -> void:
	DamageNumber.add(_stage(), at, amount, color)

static func spray(at: Vector2, kind: Dictionary, count: int, dir: Vector2, color: Color = Color.TRANSPARENT) -> void:
	Spray.burst(_stage(), at, kind, count, dir, color)

## Эффект на земле: трещины, волна, колдовской круг и другие (ground_fx.gd)
static func ground(kind: int, at: Vector2, size: float, color: Color, life: float, target: Vector2 = at) -> void:
	GroundFx.add(_stage(), kind, at, size, color, life, target)

## Короткий блик: меч чиркнул по стене
static func glint(at: Vector2, size: float, color: Color) -> void:
	Flare.add(_stage(), at, Flare.STAR, size, color)

## Кукла на миг становится белой
static func flash(rig: Node2D, color: Color = Color.WHITE, time: float = 0.08) -> void:
	if _self == null or rig.has_meta(Climb.RISING):  # недовылез: у частей свой материал
		return
	for part: Sprite2D in rig.find_children("*", "Sprite2D", true, false):
		if not part.has_meta(OWN_MATERIAL):
			part.set_meta(OWN_MATERIAL, part.material)
		part.material = _self._flash_material(color)
	var tween := _fresh_tween(rig, "flash_tween")
	tween.tween_interval(time)
	tween.tween_callback(unflash.bind(rig))

static func unflash(rig: Node2D) -> void:
	for part: Sprite2D in rig.find_children("*", "Sprite2D", true, false):
		if part.has_meta(OWN_MATERIAL):
			part.material = part.get_meta(OWN_MATERIAL)
			part.remove_meta(OWN_MATERIAL)

## Кукла сплющивается, отлетает от удара и пружинит обратно. Сам враг не сдвигается:
## настоящий отскок выталкивал бы его из-под меча и облегчал бой
static func squash(rig: Node2D, dir: float, amount: float = 0.22) -> void:
	rig.squash = Vector2(1.0 + amount, 1.0 - amount)
	rig.rotation = dir * amount * 0.8
	rig.position.x = dir * amount * 30.0
	var tween := _fresh_tween(rig, "squash_tween").set_parallel(true)
	tween.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(rig, "squash", Vector2.ONE, 0.45)
	tween.tween_property(rig, "rotation", 0.0, 0.45)
	tween.tween_property(rig, "position:x", 0.0, 0.45)

## Части куклы разлетаются. Сами части остаются на месте — спрятать их должен хозяин
static func shatter(parts: Array, dir: float, force: float = 1.0, tint: Color = Color.WHITE) -> void:
	for part: Sprite2D in parts:
		Gib.throw(_stage(), part, Vector2(dir * randf_range(60.0, 330.0) + randf_range(-90.0, 90.0), randf_range(-480.0, -140.0)) * force, tint)

## Куда отлетает враг: от героя
static func away_from_hero(from: Vector2) -> float:
	if not is_instance_valid(Signals.player):
		return 1.0
	return 1.0 if from.x >= Signals.player.global_position.x else -1.0

# ─── Настройка ───────────────────────────────────────────────────────────────

static func get_level() -> int:
	return _self._level

static func set_level(level: int) -> void:
	_self._level = clampi(level, 0, MAX_LEVEL)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("battle", "shake", _self._level)
	cfg.save(SETTINGS)

## 1.0 — как задумано (уровень 8)
static func strength() -> float:
	return _self._level / float(DEFAULT_LEVEL) if _self else 0.0

# ─── Внутри ──────────────────────────────────────────────────────────────────

# Куда добавлять искры: рядом с героем, чтобы они исчезли вместе со сценой
static func _stage() -> Node:
	var hero = Signals.player
	return hero.get_parent() if is_instance_valid(hero) and hero.is_inside_tree() else null

static func _distance(at: Vector2) -> float:
	return at.distance_to(Signals.player.global_position) if is_instance_valid(Signals.player) else INF

static func _fresh_tween(node: Node, key: String) -> Tween:
	if node.has_meta(key):
		node.get_meta(key).kill()
	var tween := node.create_tween()
	node.set_meta(key, tween)
	return tween

func _flash_material(color: Color) -> ShaderMaterial:
	if not _flash_materials.has(color):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://Juice/flash.gdshader")
		mat.set_shader_parameter("tint", color)
		_flash_materials[color] = mat
	return _flash_materials[color]

func _update_time(real: float) -> void:
	if get_tree().paused:
		_stop_left = 0.0
		_slow_left = 0.0
	_stop_left = maxf(_stop_left - real, 0.0)
	_slow_left = maxf(_slow_left - real, 0.0)
	_stop_budget = minf(_stop_budget + STOP_REFILL * real, STOP_BUDGET)
	var want := 1.0
	if _stop_left > 0.0:
		want = STOP_SCALE
	elif _slow_left > 0.0:
		want = lerpf(1.0, _slow_scale, minf(_slow_left / 0.2, 1.0))  # из замедления — плавно
	if want < 1.0:
		if not _slowed:
			_slowed = true
			_normal_scale = Engine.time_scale
		Engine.time_scale = _normal_scale * want
	elif _slowed:
		_slowed = false
		Engine.time_scale = _normal_scale

func _update_camera(real: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != _camera:
		_camera = camera
		_trauma = 0.0
		_kick = Vector2.ZERO
	_trauma = maxf(_trauma - SHAKE_FADE * real, 0.0)
	_kick = _kick.lerp(Vector2.ZERO, minf(KICK_FADE * real, 1.0))
	if camera == null:
		return
	var offset := Vector2.ZERO
	if not get_tree().paused:
		var size := _trauma * _trauma * SHAKE_PIXELS
		offset = Vector2(sin(_time * 71.0) + sin(_time * 47.0 + 1.3), sin(_time * 83.0 + 0.7) + sin(_time * 53.0)) * 0.5 * size
		offset = (offset + _kick) * strength()
		offset.y = -absf(offset.y)  # только вверх: под землёй рисунка нет
	offset.y += view_drop  # что открылось под землёй, закрыто полосой сценки
	if camera.offset != offset:
		camera.offset = offset
