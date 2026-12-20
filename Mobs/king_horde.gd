class_name KingHorde
extends Node
## Последний бой. Король пал, и вместе с золотом из него вырывается всё его войско:
## скелеты и паучки бегут к лавке. Вторая могила открывается по другую сторону лавки,
## поэтому, если добить Короля далеко в лесу, лавка какое-то время стоит без защиты.

signal finished

const FAR_GRAVE := 1100.0      # где вторая могила: за краем экрана, если герой у лавки
const FIRST_VOLLEY := 6        # столько вылетает из каждой могилы сразу, остальные — по одному
const THROW_UP := 620.0        # как высоко подбрасывает
const CLEAR_OF_SHOP := 430.0   # ближе к лавке не приземляются: герой должен успеть развернуться
const CLEAR_OF_HERO := 110.0   # и герою на голову тоже
const FLOOR_Y := 610.0

var game: Node2D
var skeletons: int = 40
var spiders: int = 30
var interval: float = 0.5      # пауза между вылетами из одной могилы
var grave_x: float             # где погиб Король
var total: int = 0

var _queue: Array[bool] = []   # кто ещё не вылетел: true — паучок
var _left := {true: 0, false: 0}  # сколько не убито, включая не вылетевших
var _wait: float = 0.0

func _ready() -> void:
	total = skeletons + spiders
	_left = {true: spiders, false: skeletons}
	for i in total:
		_queue.append(i < spiders)
	_queue.shuffle()
	for grave in _graves():
		_open(grave)
	for i in FIRST_VOLLEY:
		_throw_pair()
	_report()

func _process(delta: float) -> void:
	_wait += delta
	if _wait >= interval:
		_wait = 0.0
		_throw_pair()

func left() -> int:
	return _left[true] + _left[false]

func skeletons_left() -> int:
	return _left[false]

func spiders_left() -> int:
	return _left[true]

## Сколько скелетов ещё не вылетело (для проверки счётчиков)
func skeletons_waiting() -> int:
	return _queue.count(false)

# Могила Короля и вторая — с другой стороны от лавки
func _graves() -> Array[float]:
	return [grave_x, -FAR_GRAVE if grave_x >= 0.0 else FAR_GRAVE]

func _open(grave: float) -> void:
	var ground := Vector2(grave, Gib.GROUND - 3.0)
	Juice.ground(GroundFx.RUNES, ground, 230.0, Juice.GRAVE, total * interval / 2.0)
	Juice.ground(GroundFx.CRACK, ground, 260.0, Juice.GRAVE, 2.5)
	Juice.ground(GroundFx.WAVE, ground, 340.0, Juice.GRAVE, 0.7)
	Juice.explosion(ground, 1.0, Juice.GRAVE)

func _throw_pair() -> void:
	for grave in _graves():
		if _queue.is_empty():
			return
		_throw(_queue.pop_back(), grave)

func _throw(spider: bool, grave: float) -> void:
	var mob: CharacterBody2D = _make_spider() if spider else _make_skeleton()
	mob.position = Vector2(grave, FLOOR_Y)
	var fly_time: float = 2.0 * THROW_UP / ProjectSettings.get_setting("physics/2d/default_gravity")
	var jump := Vector2((_landing(grave) - grave) / fly_time, -THROW_UP)
	mob.set("velocity" if spider else "thrown", jump)
	mob.died.connect(_on_died.bind(spider))
	game.get_node("Mobs").add_child(mob)
	if not spider:
		mob.get_node("Light").modulate.a = game._lights_alpha
	var ground := Vector2(grave, Gib.GROUND - 3.0)
	Juice.ground(GroundFx.PILLAR, ground, 240.0, Juice.GRAVE, 0.4)
	Juice.spray(ground, Spray.SOULS, 6, Vector2.UP)
	Juice.spray(ground, Spray.STONES, 4, Vector2.UP)
	Sounds.play("Из_могилы", ground)

func _make_skeleton() -> CharacterBody2D:
	var sk: CharacterBody2D = game.skeleton_scene.instantiate()
	sk.max_health = game.horde_health
	sk.speed = roundi(game.horde_speed * randf_range(0.8, 1.2))
	sk.gold_coin_count = 1
	Global.sceleton_count += 1
	return sk

func _make_spider() -> Spider:
	var spider := Spider.new()
	spider.raider = true
	return spider

# Куда упадёт: в стороне от могилы, но не на лавку и не на героя
func _landing(grave: float) -> float:
	var side := 1.0 if grave >= 0.0 else -1.0
	var x := grave + randf_range(-280.0, 280.0)
	if x * side < CLEAR_OF_SHOP:
		x = side * (CLEAR_OF_SHOP + randf_range(0.0, 250.0))
	var gap: float = x - game.player.global_position.x
	if absf(gap) < CLEAR_OF_HERO:
		x += side * CLEAR_OF_HERO * 2.0
	return clampf(x, -game.world_edge_x + 100.0, game.world_edge_x - 100.0)

func _on_died(spider: bool) -> void:
	_left[spider] -= 1
	_report()
	if left() == 0:
		finished.emit()
		queue_free()

func _report() -> void:
	Signals.horde_changed.emit(left(), total)
