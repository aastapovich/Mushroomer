class_name SwampIntro
extends Cutscene
## Начало второго уровня: лавка на курьих ножках уходит вправо, к болоту, роняет монеты, Лукьян бежит следом.
## Потом она уже стоит на своём месте. Тексты — Story.SWAMP_SCENE.

const GAP := 330.0             # на сколько лавка впереди героя
const PACE := 170.0
const COIN_EVERY := 0.45       # раз в сколько секунд роняет монету

var game: Node2D
var _shop: Node2D
var _home: float               # где лавке стоять
var _walking: bool = false
var _time: float = 0.0
var _coin_left: float = 0.3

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
	await fade(0.0, 0.8)
	say(Story.SWAMP_SCENE[0])
	if await hold(3.2):
		say(Story.SWAMP_SCENE[1])
		hero.puppet_walk = 1.0
		await hold(2.6)
		hero.puppet_walk = 0.0
		if not skipped:
			say(Story.SWAMP_SCENE[2])
			await hold(3.6)
	await fade(1.0, 0.5)
	_settle()
	close()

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
