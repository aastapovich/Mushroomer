class_name SwampVoices
extends Node
## Голоса второго уровня: лягушки слышны тем громче, чем дальше герой зашёл на болото,
## рядом с ним булькает трясина. Филин и сова ночью — в night_owl.gd.
## Записи нарезаны в tools/sound/swamp_nature.py, громкость — в Globals/sounds.gd

const FROGS_FROM := 1500.0     # за столько точек до болота их уже слышно
const FROGS_FULL := 700.0      # на столько зайти, чтобы хор был в полный голос
const FROGS_BY_DAY := 0.45     # днём поют вполголоса
const FROGS_IN_FIGHT := 0.6    # на бое с боссом притихают
const BUBBLES := ["Болото_бульк_1", "Болото_бульк_2", "Болото_бульк_3", "Болото_бульк_4"]
const BUBBLES_EVERY := Vector2(2.5, 8.0)

var game: Node2D               # уровень (swamp.gd)

var _frogs: AudioStreamPlayer
var _loud: float = 0.0         # сейчас, 0..1
var _bubble_left: float = 3.0

func _ready() -> void:
	_frogs = Sounds.loop("Болото_лягушки", self)
	_frogs.process_mode = Node.PROCESS_MODE_ALWAYS   # на паузе поют, как и сверчки
	_frogs.volume_db = Sounds.SILENT

## Насколько громко петь лягушкам, когда герой стоит в x
func frogs_at(x: float) -> float:
	var near := smoothstep(game.border - FROGS_FROM, game.border + FROGS_FULL, x)
	return near * (1.0 if _dark() else FROGS_BY_DAY) * (FROGS_IN_FIGHT if game.boss_fight() else 1.0)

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

func _dark() -> bool:
	return game._lights_alpha > 0.5
