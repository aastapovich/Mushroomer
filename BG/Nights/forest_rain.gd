class_name ForestRain
extends Node
## Дождь на первом уровне: один раз днём и один раз ночью, потом через неделю снова. Только для красоты (storm.gd, mild).

const DAY_RAIN := 3            # в этот день — днём
const NIGHT_RAIN := 5          # а в этот — ночью
const AGAIN := 7
const LONG := {"day": 45.0, "night": 70.0}

var game: Node                 # game.gd
var rain: StormNight = null
var _left: float = 0.0
var _done: Array = []          # какие дожди уже прошли: [день, когда]

func _process(delta: float) -> void:
	if game.cutscene or game.chasing or game._defeated:
		return
	if is_instance_valid(rain):
		_left -= delta
		if _left <= 0.0 or game.state == game.DAY:
			rain.on = false
			rain = null
		return
	var day: int = (game.current_day - 1) % AGAIN + 1
	if game.state == game.EVENING and day == DAY_RAIN:
		_start("day")
	elif game.deep_night() and day == NIGHT_RAIN:
		_start("night")

func _start(when: String) -> void:
	if [game.current_day, when] in _done or game.boss_fight():
		return
	_done.append([game.current_day, when])
	rain = StormNight.new()
	rain.game = game
	rain.mild = true
	rain.full = 0.7 if when == "day" else 1.0
	_left = LONG[when]
	game.add_child(rain)

func rains() -> bool:
	return is_instance_valid(rain) and rain.power > 0.25
