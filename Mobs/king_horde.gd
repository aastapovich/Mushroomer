class_name KingHorde
extends Node
## Последний бой. Король пал, и вместе с золотом из него вырывается всё его войско:
## первые выскакивают из могилы, остальные идут к лавке из-за краёв экрана с обеих сторон.
## Живых не больше limit: погиб один — вместо него выходит следующий. Так слабый компьютер
## не захлёбывается, а войско не кончается за один взмах.

signal finished

const FIRST_VOLLEY := 4        # столько вылетает из могилы разом, остальные — по одному
const REINFORCE_X := 1000.0    # откуда идёт подкрепление (± от лавки)…
const OFF_SCREEN := 100.0      # …но всегда хотя бы на столько дальше края экрана
const REINFORCE_PAUSE := 0.7   # пауза между подкреплениями, даже если погибло сразу много
const REINFORCE_AFTER := 3.0   # первое — когда игрок уже рассмотрел могилу
const THROW_UP := 620.0        # как высоко подбрасывает
const CLEAR_OF_SHOP := 430.0   # ближе к лавке не приземляются: герой должен успеть развернуться
const CLEAR_OF_HERO := 110.0   # и герою на голову тоже
const FLOOR_Y := 610.0

var game: Node2D
var skeletons: int = 40
var spiders: int = 30
var from_grave: int = 16       # столько вырывается из могилы
var limit: int = 24            # больше живых сразу не бывает
var interval: float = 0.5      # пауза между вылетами из могилы
var grave_x: float             # где погиб Король
var total: int = 0

var _queue: Array[bool] = []   # кто ещё не вылетел: true — паучок
var _left := {true: 0, false: 0}  # сколько не убито, включая не вылетевших
var _grave_wait: float = 0.0
var _edge_wait: float = REINFORCE_AFTER
var _side: float = 1.0         # с какой стороны придёт следующее подкрепление

func _ready() -> void:
	total = skeletons + spiders
	_left = {true: spiders, false: skeletons}
	for i in total:
		_queue.append(i < spiders)
	_queue.shuffle()
	from_grave = mini(from_grave, total)
	_side = -1.0 if grave_x >= 0.0 else 1.0  # сначала с той стороны, где могилы нет
	_open()
	for i in FIRST_VOLLEY:
		_throw()
	_report()

func _process(delta: float) -> void:
	_grave_wait += delta
	_edge_wait -= delta
	if _grave_wait >= interval:
		_grave_wait = 0.0
		_throw()
	# Кто ещё сидит в могиле, тоже занимает место, и выйти он должен из неё
	if _edge_wait <= 0.0 and _queue.size() > from_grave and alive() + from_grave < limit:
		_edge_wait = REINFORCE_PAUSE
		_reinforce()

## Сколько сейчас бегает по карте
func alive() -> int:
	return left() - _queue.size()

func left() -> int:
	return _left[true] + _left[false]

func skeletons_left() -> int:
	return _left[false]

func spiders_left() -> int:
	return _left[true]

## Сколько скелетов ещё не вылетело (для проверки счётчиков)
func skeletons_waiting() -> int:
	return _queue.count(false)

func _open() -> void:
	var ground := Vector2(grave_x, Gib.GROUND - 3.0)
	Juice.ground(GroundFx.RUNES, ground, 230.0, Juice.GRAVE, from_grave * interval)
	Juice.ground(GroundFx.CRACK, ground, 260.0, Juice.GRAVE, 2.5)
	Juice.ground(GroundFx.WAVE, ground, 340.0, Juice.GRAVE, 0.7)
	Juice.explosion(ground, 1.0, Juice.GRAVE)

# Вылетает из могилы Короля
func _throw() -> void:
	if from_grave <= 0 or _queue.is_empty():
		return
	from_grave -= 1
	var spider: bool = _queue.pop_back()
	var fly_time: float = 2.0 * THROW_UP / ProjectSettings.get_setting("physics/2d/default_gravity")
	_send(spider, grave_x, Vector2((_landing(grave_x) - grave_x) / fly_time, -THROW_UP))
	var ground := Vector2(grave_x, Gib.GROUND - 3.0)
	Juice.ground(GroundFx.PILLAR, ground, 240.0, Juice.GRAVE, 0.4)
	Juice.spray(ground, Spray.SOULS, 6, Vector2.UP)
	Juice.spray(ground, Spray.STONES, 4, Vector2.UP)
	Sounds.play("Из_могилы", ground)

# Выходит из-за края экрана, по очереди слева и справа
func _reinforce() -> void:
	var view: float = get_viewport().get_visible_rect().size.x / 2.0 + OFF_SCREEN
	var camera := get_viewport().get_camera_2d()
	var center: float = camera.get_screen_center_position().x if camera else game.player.global_position.x
	var x := _side * REINFORCE_X
	if absf(x - center) < view:
		x = center + _side * view
	_send(_queue.pop_back(), clampf(x, -game.world_edge_x + 100.0, game.world_edge_x - 100.0))
	_side = -_side

func _send(spider: bool, x: float, jump := Vector2.ZERO) -> void:
	var mob: CharacterBody2D = _make_spider() if spider else _make_skeleton()
	mob.position = Vector2(x, FLOOR_Y)
	mob.set("velocity" if spider else "thrown", jump)
	if not spider:
		mob.from_ground = jump == Vector2.ZERO
	mob.died.connect(_on_died.bind(spider))
	game.get_node("Mobs").add_child(mob)
	if not spider:
		mob.get_node("Light").modulate.a = game._lights_alpha
		mob.anim_flip.self_modulate = Juice.GHOST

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
