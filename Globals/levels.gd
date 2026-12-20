class_name Levels
extends RefCounted
## Уровни сложности. Все числа здесь; выбранный уровень — Global.level.

enum {EASY, MEDIUM, HARD}

const LIST := [
	{"name": "Лёгкий", "text": "", #Врагов меньше, удары слабее. Чтобы узнать историю
		"skeleton_damage": 1.0,    # во сколько раз больнее скелеты бьют героя и лавку
		"wave": 0.7,               # во сколько раз больше скелетов ночью
		"mushroom_health": 150,    # здоровье гриба в первый день
		"mushroom_growth": 5,      # сколько прибавляется каждый следующий день
		"boss": 0.8,               # здоровье домов монстров и Короля
		"king_damage": 0.6},       # во сколько раз больнее бьёт и топает Король
	{"name": "Средний", "text": "", #Скелеты бьют больно, грибы крепнут с каждым днём
		"skeleton_damage": 2.0, "wave": 1.0, "mushroom_health": 200, "mushroom_growth": 10, "boss": 1.0, "king_damage": 0.8},
	{"name": "Сложный", "text": "", #Толпы скелетов и очень крепкие враги. Для знатоков
		"skeleton_damage": 2.25, "wave": 1.1, "mushroom_health": 250, "mushroom_growth": 15, "boss": 1.15, "king_damage": 1.0},
]

const SLOW_AFTER_DAY := 6   ## После этого дня враги крепнут и прибывают медленнее
const SLOW_GROWTH := 0.5    ## Во сколько раз медленнее (1.0 — как раньше, 0.0 — больше не растут)

static func now() -> Dictionary:
	return LIST[Global.level]

static func mushroom_health() -> int:
	return now()["mushroom_health"] + roundi((growth_day(Global.day) - 1.0) * now()["mushroom_growth"])

## Какому дню соответствует сила врагов: 6-й — шестой, 8-й — седьмой, 10-й — восьмой
static func growth_day(day: int) -> float:
	return minf(day, SLOW_AFTER_DAY) + maxf(day - SLOW_AFTER_DAY, 0.0) * SLOW_GROWTH

## Уровень из сохранения. В старых его нет — средний
static func saved(path: String) -> int:
	var cfg := ConfigFile.new()
	cfg.load(path)
	return clampi(cfg.get_value("world", "level", MEDIUM), EASY, HARD)
