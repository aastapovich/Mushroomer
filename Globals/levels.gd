class_name Levels
extends RefCounted
## Уровни сложности. Выбранный — Global.level, числа — в balance.gd (DIFFICULTY).

enum {EASY, MEDIUM, HARD}

const LIST := [
	{"name": "Лёгкий", "text": ""},   # Врагов меньше, удары слабее. Чтобы узнать историю
	{"name": "Средний", "text": ""},  # Скелеты бьют больно, грибы крепнут с каждым днём
	{"name": "Сложный", "text": ""},  # Толпы скелетов и очень крепкие враги. Для знатоков
]

static func now() -> Dictionary:
	return LIST[Global.level]

static func mushroom_health() -> int:
	return roundi(Balance.difficulty("mushroom_health") * Tuning.share("mushroom.health") + (growth_day(Global.day) - 1.0) * Balance.difficulty("mushroom_growth"))

## Какому дню соответствует сила врагов: 6-й — шестой, 8-й — седьмой, 10-й — восьмой
static func growth_day(day: int) -> float:
	return minf(day, Balance.SLOW_AFTER_DAY) + maxf(day - Balance.SLOW_AFTER_DAY, 0.0) * Balance.SLOW_GROWTH

## Уровень из сохранения. В старых его нет — средний
static func saved(path: String) -> int:
	var cfg := ConfigFile.new()
	cfg.load(path)
	return clampi(cfg.get_value("world", "level", MEDIUM), EASY, HARD)
