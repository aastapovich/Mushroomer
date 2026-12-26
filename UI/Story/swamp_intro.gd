class_name SwampIntro
extends Cutscene
## Начало второго уровня: лавка на курьих ножках уходит вправо, к болоту, роняет монеты, Лукьян бежит следом.
## Потом край болота: лавка приходит на своё место и садится, а из воды на неё открываются глаза. Тексты — Story.SWAMP_SCENE.

const GAP := 330.0             # на сколько лавка впереди героя
const PACE := 170.0
const ARRIVE := 330.0          # столько ей идти до места, когда показываем край болота
const VIEW := 215.0            # камера правее лавки: видно и лес, и воду
const EYES_AT := [Vector2(395.0, 0.75), Vector2(500.0, 0.15), Vector2(552.0, 0.95), Vector2(452.0, 0.35)]  # где в воде глаза и насколько они близко
const COIN_EVERY := 0.45       # раз в сколько секунд роняет монету

var game: Node2D
var _shop: Node2D
var _home: float               # где лавке стоять
var _walking: bool = false
var _time: float = 0.0
var _coin_left: float = 0.3
var _camera: Camera2D
var _mobs: Array = []
var _eyes: Array[KikimoraEyes] = []

func _ready() -> void:
	super._ready()
	_shop = Signals.shop
	_play()

func _play() -> void:
	var hero: CharacterBody2D = game.player
	_black.color.a = 1.0
	_home = _shop.global_position.x
	_shop.global_position.x = hero.global_position.x + GAP
	_shop.get_node("Progress").hide()
	hero.anim.flip_h = false
	_shop.legs.plant()
	_shop.legs.lift = ChickenLegs.STAND
	_shop.legs.walking = true
	_shop.legs.stomped.connect(_on_stomp)
	_walking = true
	var voices := forest()
	voices.next_in = 1.0
	var face: HeroFace = hero.rig.face
	face.express("follow")
	await fade(0.0, 0.8)
	say(Story.SWAMP_SCENE[0])
	if await hold(3.2):
		say(Story.SWAMP_SCENE[1])
		hero.puppet_walk = 1.0
		face.express("call")
		await hold(2.6)
		hero.puppet_walk = 0.0
	if not skipped:
		await _arrival()
	voices.hush(0.0, 0.5)
	await fade(1.0, 0.5)
	_hide_mobs(false)
	if _camera:
		game.player.get_node("Camera2D").make_current()
		_camera.queue_free()
	for eyes in _eyes:
		eyes.queue_free()
	_settle()
	close()

# Героя тут нет: он ещё в лесу
func _arrival() -> void:
	await fade(1.0, 0.45)
	clear_caption()
	_hide_mobs(true)
	_coin_left = INF
	_shop.global_position.x = _home - ARRIVE
	_shop.legs.plant()
	_camera = Camera2D.new()
	_camera.position = Vector2(_home + VIEW, get_viewport().get_camera_2d().get_screen_center_position().y - Juice.view_drop)   # взгляд вниз Juice прибавит сам
	game.add_child(_camera)
	_camera.make_current()
	await fade(0.0, 0.6)
	say(Story.SWAMP_SCENE[2])
	while _shop.global_position.x < _home and not skipped:
		await get_tree().process_frame
	_walking = false
	_shop.legs.walking = false
	if skipped:
		return
	_shop.global_position.x = _home
	_shop.sit_down()
	if not await hold(1.3):
		return
	say(Story.SWAMP_SCENE[3])
	for at in EYES_AT:
		var eyes := KikimoraEyes.new()
		eyes.watch = _shop
		eyes.position.x = _home + at.x
		game.add_child(eyes)
		eyes.settle(at.y)
		_eyes.append(eyes)
		if not await hold(0.55):
			return
	await hold(2.6)

# Скелеты у лавки испортили бы тишину: ждут, пока сценка кончится
func _hide_mobs(on: bool) -> void:
	if on:
		_mobs = get_tree().get_nodes_in_group("skeletons") + get_tree().get_nodes_in_group("mushrooms")
	for mob in _mobs:
		if is_instance_valid(mob):
			mob.visible = not on
			mob.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

# Лавка дошла: садится на своё место, ножки прячутся
func _settle() -> void:
	_walking = false
	_shop.legs.walking = false
	_shop.legs.stomped.disconnect(_on_stomp)
	_shop.legs.lift = 0.0
	_shop.global_position.x = _home
	_shop.get_node("Progress").show()

func _process(delta: float) -> void:
	if not _walking:
		return
	_time += delta
	_shop.global_position.x += PACE * delta
	_shop.legs.lift = ChickenLegs.STAND + sin(_time * TAU / (ChickenLegs.STEP_TIME * 2.0)) * 10.0
	_coin_left -= delta
	if _coin_left <= 0.0:
		_coin_left = COIN_EVERY
		Gold.spawn(game.get_node("Mobs"), _shop.global_position + Vector2(-60.0, -40.0), 1, 60.0, 180.0)

func _on_stomp(at: Vector2) -> void:
	Sounds.play("Лавка_шаг", at, 0.08)
	Juice.shake_at(at, 0.06)
