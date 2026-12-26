class_name MorningTreat
extends Node
## Утренние грибы второго уровня. Со второго дня лавочник с утра ставит на прилавок поднос с тремя грибами.
## Один можно съесть: он действует до следующего утра, и у каждого есть своя расплата.
## Гриб для лавки — покупной, раз в сутки (feed_hut): сытая ночью встаёт на ножки и пинает скелетов (hut_kick.gd).
## Числа — в Globals/balance.gd, экран выбора — UI/Trade/morning_screen.gd.

const FIRST_DAY := 2
const YAGA_WAITS := 40.0       # Яга сама не прилетит, пока герой не успел дойти до подноса
const KINDS := {
	"red": {"name": "Красный гриб", "gives": "Палка бьёт сильнее на треть", "takes": "Но здоровья меньше на пятую часть"},
	"blue": {"name": "Синий гриб", "gives": "Молния готова вдвое быстрее", "takes": "Но ноги тяжелее: бегаешь медленнее"},
	"gold": {"name": "Золотой гриб", "gives": "С врагов вдвое больше монет", "takes": "Но ночью скелетов придёт больше"},
}

var game: Node                 # swamp.gd
var eaten: String = ""         ## какой гриб действует на героя
var hut_fed: bool = false      ## избушка сыта
var tasted: bool = false       ## хоть раз уже выбирал: подсказка больше не нужна
var _day: int = 0              # в какой день выбрал
var _fed_day: int = 0          # и в какой накормил лавку
var _seen_day: int = 0
var _pleased: float = 0.0      # столько ещё избушка щурится или дуется
var tray: MorningTray
var eye: HutEye
var kicks: HutKick

func _ready() -> void:
	Global.ensure_key("mushrooms", KEY_G)
	eye = HutEye.new()
	tray = MorningTray.new()
	Signals.shop.visual.add_child(eye)
	Signals.shop.visual.add_child(tray)
	kicks = HutKick.new()
	kicks.game = game
	add_child(kicks)

## Поднос на прилавке: утро уже настало, всё спокойно, и сегодня ещё не выбирали
func tray_out() -> bool:
	return game.current_day >= FIRST_DAY and _day != game.current_day and not game.deep_night() and game._calm() \
		and not (game.cutscene or game.chasing or game._defeated) and game.shop_open() \
		and game.boss_state != game.Boss.ALIVE and game.yaga_state != game.YagaState.HERE

func chosen_today() -> bool:
	return _day == game.current_day

func _process(delta: float) -> void:
	if _seen_day != game.current_day:
		_seen_day = game.current_day
		_new_morning()
	tray.out = tray_out()
	tray.calls = tray.out and game._near_shop
	_pleased = maxf(_pleased - delta, 0.0)
	_watch_eye()

func _new_morning() -> void:
	if (eaten != "" and _day != game.current_day) or (hut_fed and _fed_day != game.current_day):
		eaten = eaten if _day == game.current_day else ""
		hut_fed = _fed_day == game.current_day
		_apply()
	if game.current_day >= FIRST_DAY and _day != game.current_day:
		game.yaga_waits(YAGA_WAITS)

func _watch_eye() -> void:
	var hero: Node2D = Signals.player
	if kicks.up:
		eye.mood = HutEye.Mood.OPEN
		eye.target = kicks.watching()
	elif hut_fed:
		eye.mood = HutEye.Mood.HAPPY
	elif _pleased > 0.0:
		eye.mood = HutEye.Mood.SHUT   # обиделась
	elif tray.out:
		eye.mood = HutEye.Mood.OPEN
		var near := absf(hero.global_position.x - Signals.shop.global_position.x) < 420.0
		eye.target = hero.global_position if near and fmod(Time.get_ticks_msec() / 1000.0, 7.0) < 4.0 else tray.spot(1)
	else:
		eye.mood = HutEye.Mood.GONE

func open() -> void:
	game.get_tree().paused = true
	var screen := MorningScreen.new()
	screen.treat = self
	screen.game = game
	screen.closed.connect(func(): game.get_tree().paused = false)
	game.add_child(screen)

## Съел гриб с подноса
func take(kind: String) -> void:
	_day = game.current_day
	tasted = true
	eaten = kind
	_pleased = 4.0
	_apply()
	game.get_node("UI/HUD").hint(KINDS[kind]["gives"])

## Купили гриб для лавки: сыта до утра, хоть днём корми, хоть посреди осады
func feed_hut() -> void:
	_fed_day = game.current_day
	hut_fed = true
	_apply()
	Sounds.play("Лавка_скрип", Signals.shop.global_position, 0.0, 1.35)
	game.get_node("UI/HUD").hint("Лавка сыта: ночью не подпустит скелетов")

func _apply() -> void:
	var hero = Signals.player
	hero.stick_power = Balance.MUSHROOM_STICK if eaten == "red" else 1.0
	hero.lightning_rest = Balance.MUSHROOM_LIGHTNING if eaten == "blue" else 1.0
	hero.pace = Balance.MUSHROOM_PACE if eaten == "blue" else 1.0
	hero.lightning_left = minf(hero.lightning_left, hero.lightning_cooldown * hero.lightning_rest)
	Gold.plenty = Balance.MUSHROOM_GOLD if eaten == "gold" else 1
	game.wave_share = Balance.MUSHROOM_WAVE if eaten == "gold" else 1.0
	game.health_share = Balance.MUSHROOM_HEALTH if eaten == "red" else 1.0
	game.set_upgrades({})
	hero.health = mini(hero.health, hero.max_health)
	Signals.player_health_changed.emit(hero.health)
	game.hut.fed = hut_fed
	kicks.fed = hut_fed
	game.get_node("UI/HUD").show_mushroom(MorningTray.ART[eaten] if eaten != "" else null)

func save(cfg: ConfigFile) -> void:
	cfg.set_value("morning", "day", _day)
	cfg.set_value("morning", "eaten", eaten)
	cfg.set_value("morning", "hut_fed", hut_fed)
	cfg.set_value("morning", "fed_day", _fed_day)
	cfg.set_value("morning", "tasted", tasted)

func restore(cfg: ConfigFile) -> void:
	_day = cfg.get_value("morning", "day", 0)
	tasted = cfg.get_value("morning", "tasted", false)
	var today: bool = _day == game.current_day   # на рассвете игра сохраняется раньше, чем пройдёт вчерашний гриб
	eaten = cfg.get_value("morning", "eaten", "") if today else ""
	_fed_day = cfg.get_value("morning", "fed_day", _day)   # в старых сохранениях кормили с подноса
	hut_fed = cfg.get_value("morning", "hut_fed", false) and _fed_day == game.current_day
	_apply()
