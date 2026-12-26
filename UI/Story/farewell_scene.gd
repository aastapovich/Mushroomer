class_name FarewellScene
extends Cutscene
## Финал «Проводить лавку»: рассвет, лавка встаёт на курьи ножки и уходит вправо, роняя монеты.
## Лукьян стоит, пока она не скроется за краем экрана, потом игрок сам идёт по следу: game.begin_chase().
## Тексты — Story.FAREWELL_SCENE и Story.WOW.

const HERO_GAP := 260.0        # где герой стоит слева от лавки
const PACE := Vector2(80.0, 210.0)     # как быстро лавка идёт сначала и когда разойдётся
const SPEED_UP := 45.0         # на сколько прибавляет за секунду
const COIN_EVERY := Vector2(0.4, 0.8)  # раз в сколько секунд роняет монету
const BOB := 10.0              # на сколько лавка качается на ходу
const HALF := 260.0            # полширины лавки с крышей: столько ей пройти за край, чтобы скрыться

var game: Node2D
var _hero: CharacterBody2D
var _shop: Node2D
var _walking: bool = false
var _pace: float = PACE.x
var _time: float = 0.0
var _coin_left: float = 1.0

func _ready() -> void:
	super._ready()
	_hero = game.player
	_shop = Signals.shop
	_play()

func _play() -> void:
	await fade(1.0, 0.8)
	_clear_stage()
	var text: Array = Story.FAREWELL_SCENE
	_hero.global_position.x = _shop.global_position.x - HERO_GAP
	_hero.velocity = Vector2.ZERO
	_hero.anim.flip_h = false
	_hero.get_node("Camera2D").reset_smoothing()
	game.set_night(false, 5.0)
	var voices := forest()
	voices.next_in = 2.5
	_feel("tired")
	await fade(0.0, 1.2)
	# 1. Рассвет, тишина
	say(text[0])
	if await hold(4.0):
		# 2. «Ну вот и всё…» — лавка скрипит
		_feel("wistful")
		say(text[1])
		Sounds.play("Лавка_скрип", _shop.global_position, 0.05)
		if await hold(3.5):
			# 3. Лавка трогается с места — и сразу лицо Лукьяна крупно: встаёт на курьи ножки она у него в глазах. Ого!
			_shop.stand_up()
			if await hold(0.35):
				await _close_up()
			# 4. И вот она вся. Долго не стоит (просил автор): шагает, пока строка ещё печатается
			if not skipped:
				_feel("awe")
				say(text[2])
				await hold(0.7)
	if not skipped:
		# 5. И уходит, роняя монеты. Герой ждёт, пока она не скроется
		_go()
		_feel("follow")
		await hold(1.9)
		if not skipped:
			_feel("sad")
			say(text[3])
		while not _gone() and not skipped:
			await get_tree().process_frame
		await hold(0.6)
	_walking = false
	voices.hush(0.0, 0.5)
	close()

func _feel(mood: String) -> void:
	_hero.rig.face.express(mood)

# Крупный план закрывает собой лес, но лежит под чёрными полосами
func _close_up() -> void:
	var shot := WowShot.new()
	shot.level = _shop.visual.level
	add_child(shot)
	move_child(shot, 0)
	await shot.play(self)
	shot.queue_free()

# На любом экране: крыша ушла за правый край
func _gone() -> bool:
	var left := _shop.global_position.x - HALF
	return (_shop.get_viewport().get_canvas_transform() * Vector2(left, 0.0)).x > _shop.get_viewport_rect().size.x

# В кадре только герой и лавка: мобы и дома замирают и прячутся. Добыча на земле остаётся
func _clear_stage() -> void:
	for node in game.get_node("Mobs").get_children():
		if node.is_in_group("loot"):
			continue
		if node is CanvasItem:
			node.visible = false
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for house in ["House/MonsterHouse", "House/MonsterHouse2"]:
		if game.has_node(house):
			game.get_node(house).process_mode = Node.PROCESS_MODE_DISABLED
	_shop.get_node("Progress").hide()
	_hero.poison_left = 0.0
	_hero.rig.modulate = Color.WHITE

func _go() -> void:
	var legs: ChickenLegs = _shop.legs
	legs.facing = 1.0
	legs.walking = true
	legs.stomped.connect(_on_stomp)
	_walking = true

func _process(delta: float) -> void:
	if not _walking:
		return
	_time += delta
	_pace = move_toward(_pace, PACE.y, SPEED_UP * delta)
	_shop.global_position.x += _pace * delta
	_shop.legs.lift = ChickenLegs.STAND + sin(_time * TAU / (ChickenLegs.STEP_TIME * 2.0)) * BOB
	_coin_left -= delta
	if _coin_left <= 0.0:
		_coin_left = randf_range(COIN_EVERY.x, COIN_EVERY.y)
		Gold.spawn(game.get_node("Mobs"), _shop.global_position + Vector2(-60.0, -40.0), 1, 60.0, 180.0)

func _on_stomp(at: Vector2) -> void:
	Sounds.play("Лавка_шаг", at, 0.08)
	Juice.spray(at, Spray.DUST, 6, Vector2.UP)
	Juice.shake_at(at, 0.06)
