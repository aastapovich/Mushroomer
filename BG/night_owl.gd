class_name NightOwl
extends Node
## Ночью где-то на дереве ухает филин, изредка отзывается сова. На обоих уровнях; в сценках — ForestVoices.night().
## Записи режут tools/sound/owl_geese.py и swamp_nature.py, громкость — в Globals/sounds.gd

const CALLS := ["Филин_1", "Филин_2", "Филин_3", "Филин_1", "Филин_2", "Сова_1", "Сова_2", "Сова_3"]
const EVERY := Vector2(22.0, 50.0)
const FIRST := Vector2(4.0, 12.0)      # после темноты

var game: Node2D               # уровень (game.gd)
var forest_to: float = INF     # дальше этого места деревьев нет: там болото
var next_in: float = 8.0
var _was_dark: bool = false

func _process(delta: float) -> void:
	if game.cutscene or not is_instance_valid(game.player):
		return
	var dark: bool = game._lights_alpha > 0.5
	if dark and not _was_dark:
		next_in = randf_range(FIRST.x, FIRST.y)
	_was_dark = dark
	if not dark or game.boss_fight():
		return
	next_in -= delta
	if next_in <= 0.0:
		next_in = randf_range(EVERY.x, EVERY.y)
		hoot()

func hoot() -> void:
	var x: float = game.player.global_position.x + randf_range(400.0, 1100.0) * [-1.0, 1.0].pick_random()
	Sounds.play(CALLS.pick_random(), Vector2(minf(x, forest_to), 200.0), 0.03)
