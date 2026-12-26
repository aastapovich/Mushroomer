class_name SwampFarewell
extends FarewellScene
## Конец болота: рассвет, лавка прощается, щурится глазом и уходит дальше, роняя монеты. Лукьян идёт за сдачей,
## но её уносит кикимора. Махнул рукой — и домой (home_scene.gd). Тексты — Story.SWAMP_FAREWELL.

const COINS_AT := [470.0, 505.0, 545.0]   # сюда падает сдача: на брёвна, у самой воды
const THIEF_AT := 690.0        # здесь выныривает кикимора
const HERO_STOP := 235.0       # край болота: дальше Лукьян не идёт

var _eye: HutEye
var _coins: Array = COINS_AT.duplicate()

func _play() -> void:
	_coin_left = INF               # монеты роняет не как попало, а куда надо
	await fade(1.0, 1.0)
	_set_stage()
	var voices := forest()
	voices.next_in = 2.0
	_feel("tired")
	await fade(0.0, 1.2)
	var text: Array = Story.SWAMP_FAREWELL
	say(text[0])
	if await hold(3.6):
		await _goodbye(text)
	if not skipped:
		await _change(text)
	clear_caption()
	voices.hush(0.0, 1.1)
	await fade(1.0, 1.1)
	_walking = false
	Home.go(get_tree(), game.level_number)

func _set_stage() -> void:
	_clear_stage()
	for coin in get_tree().get_nodes_in_group("loot"):
		coin.queue_free()
	game.treat.process_mode = Node.PROCESS_MODE_DISABLED   # глазом и подносом распоряжается сценка
	game.treat.tray.out = false
	game.hut.process_mode = Node.PROCESS_MODE_DISABLED
	_shop.global_position.x = game.hut._home
	_shop.legs.walking = false
	_shop.legs.facing = 1.0
	_shop.legs.lift = 0.0
	_eye = game.treat.eye
	_eye.mood = HutEye.Mood.GONE
	_hero.global_position.x = _shop.global_position.x - HERO_GAP
	_hero.velocity = Vector2.ZERO
	_hero.anim.flip_h = false
	_hero.get_node("Camera2D").reset_smoothing()
	game.set_night(false, 4.0)

# «Ступай домой» — встаёт на ножки, находит Лукьяна глазом и щурится
func _goodbye(text: Array) -> void:
	_feel("wistful")
	say(text[1])
	if not await hold(3.4):
		return
	_shop.stand_up()
	_feel("awe")
	_eye.target = _hero.global_position
	_eye.mood = HutEye.Mood.OPEN
	if not await hold(1.5):
		return
	say(text[2])
	if not await hold(3.6):
		return
	_eye.mood = HutEye.Mood.HAPPY
	_feel("glad")
	Sounds.play("Лавка_скрип", _shop.global_position, 0.0, 1.35)
	if await hold(1.1):
		_eye.mood = HutEye.Mood.OPEN

# Лавка уходит, сдача падает на брёвна — и достаётся не ему
func _change(text: Array) -> void:
	clear_caption()
	_go()
	_feel("follow")
	if not await hold(1.6):
		return
	_hero.puppet_walk = 1.0
	while _hero.global_position.x < HERO_STOP and not skipped:
		await get_tree().process_frame
	_hero.puppet_walk = 0.0
	while not (_gone() and _coins.is_empty()) and not skipped:
		await get_tree().process_frame
	_walking = false
	if skipped:
		return
	_feel("glad")
	say(text[3])
	var thief := Kikimora.new()
	thief.plan = Kikimora.Plan.COINS
	thief.border = game.border
	thief.position.x = THIEF_AT
	game.get_node("Mobs").add_child(thief)
	if not await hold(1.6):
		return
	_feel("scared")              # кто это там?
	if not await hold(1.0):
		return
	_feel("cross")
	if not await hold(2.0):
		return
	say(text[4])
	_feel("sad")
	if not await hold(1.2):
		return
	_hero.puppet_walk = -1.0
	await hold(3.4)

func _process(delta: float) -> void:
	super._process(delta)
	if _eye:
		_eye.target = _hero.global_position
	if _walking and not _coins.is_empty() and _shop.global_position.x > _coins[0] + 70.0:
		Gold.spawn(game.get_node("Mobs"), Vector2(_coins.pop_front(), _shop.global_position.y - 60.0), 1, 20.0, 40.0)
