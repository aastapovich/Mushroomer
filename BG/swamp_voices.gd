class_name SwampVoices
extends Node
## Голоса второго уровня: лягушки слышны тем громче, чем дальше герой зашёл на болото,
## рядом с ним булькает трясина, а ночью из леса ухает сова.
## Записи нарезаны в tools/sound/swamp_nature.py, громкость — в Globals/sounds.gd

const FROGS_FROM := 1500.0     # за столько точек до болота их уже слышно
const FROGS_FULL := 700.0      # на столько зайти, чтобы хор был в полный голос
const FROGS_BY_DAY := 0.45     # днём поют вполголоса
const FROGS_IN_FIGHT := 0.6    # на бое с боссом притихают
const BUBBLES := ["Болото_бульк_1", "Болото_бульк_2", "Болото_бульк_3", "Болото_бульк_4"]
const BUBBLES_EVERY := Vector2(2.5, 8.0)
const OWLS := ["Сова_1", "Сова_1", "Сова_2", "Сова_2", "Сова_3"]
const OWL_EVERY := Vector2(22.0, 50.0)
const OWL_FIRST := Vector2(4.0, 12.0)   # после темноты

var game: Node2D               # уровень (swamp.gd)

var _frogs: AudioStreamPlayer
var _loud: float = 0.0         # сейчас, 0..1
var _bubble_left: float = 3.0
var _owl_left: float = 8.0
var _was_dark: bool = false

func _ready() -> void:
	_frogs = Sounds.loop("Болото_лягушки", self)
	_frogs.process_mode = Node.PROCESS_MODE_ALWAYS   # на паузе поют, как и сверчки
	_frogs.volume_db = Sounds.SILENT

## Насколько громко петь лягушкам, когда герой стоит в x
func frogs_at(x: float) -> float:
	var near := smoothstep(game.border - FROGS_FROM, game.border + FROGS_FULL, x)
	return near * (1.0 if _dark() else FROGS_BY_DAY) * (FROGS_IN_FIGHT if _boss_fight() else 1.0)

func _process(delta: float) -> void:
	if not is_instance_valid(game.player):
		return
	var x: float = game.player.global_position.x
	_loud = move_toward(_loud, frogs_at(x), delta * 0.4)
	_frogs.volume_db = Sounds.db("Болото_лягушки") + linear_to_db(maxf(_loud, 0.001))
	if game.cutscene:
		return
	if x > game.border + 200.0:
		_bubble_left -= delta
		if _bubble_left <= 0.0:
			_bubble_left = randf_range(BUBBLES_EVERY.x, BUBBLES_EVERY.y)
			var at := maxf(x + randf_range(150.0, 700.0) * [-1.0, 1.0].pick_random(), game.border + 100.0)
			Sounds.play(BUBBLES.pick_random(), Vector2(at, Gib.GROUND), 0.15)
	var dark := _dark()
	if dark and not _was_dark:
		_owl_left = randf_range(OWL_FIRST.x, OWL_FIRST.y)
	_was_dark = dark
	if dark and not _boss_fight():
		_owl_left -= delta
		if _owl_left <= 0.0:
			_owl_left = randf_range(OWL_EVERY.x, OWL_EVERY.y)
			hoot()

## Сидит где-то на дереве: в лесу или на самом его краю
func hoot() -> void:
	var x: float = game.player.global_position.x + randf_range(400.0, 1100.0) * [-1.0, 1.0].pick_random()
	Sounds.play(OWLS.pick_random(), Vector2(minf(x, game.border - 200.0), 200.0), 0.03)

func _dark() -> bool:
	return game._lights_alpha > 0.5

func _boss_fight() -> bool:
	return game.yaga_state == game.YagaState.HERE or is_instance_valid(game.king) and game.king.alive
