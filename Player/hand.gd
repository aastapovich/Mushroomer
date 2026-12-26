class_name Hand
extends RefCounted
## Рука игрока: через сколько секунд после прошлого нажатия он жмёт второй и третий удар серии.
## Паузы ловит урок (UI/Story/lesson.gd), вокруг них стоят «ловушки»: попал — удар вышел, мимо — серия сорвалась.
## После урока ловушка широкая и сужается, пока выходят серии; середина тихо идёт за рукой.
## Числа — COMBO_… в balance.gd. Рука одна на все игры и лежит в настройках.

const SETTINGS := "user://settings.cfg"
const USUAL := 0.25        ## середина, пока урока не было
const EARLIEST := 0.08     ## раньше ловушка не начинается: иначе хватит просто колотить
const ENOUGH := 3          ## меньше нажатий урок не считает
const STEADY := 0.04       ## обычный разброс. Рука гуляет сильнее — ловушка чуть шире…
const LOOSE := 0.03        ## …но не больше, чем на столько
const FOLLOW := 0.05       ## дальше этого от урока середина не уходит
const RECENT := 20         ## по скольким последним ударам она идёт
const SAVE_EVERY := 10     ## раз в сколько серий записывать

static var base: Array[float] = [USUAL, USUAL]     # середины из урока: второй удар, третий
static var center: Array[float] = [USUAL, USUAL]   # и какие они сейчас
static var loose: Array[float] = [0.0, 0.0]
static var wins: int = 0                           # серий после урока
static var learned: bool = false                   # урок пройден
static var recent := [[], []]                      # последние удачные паузы

static func start() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	learned = cfg.get_value("hand", "learned", false)
	wins = cfg.get_value("hand", "wins", 0)
	for i in 2:
		base[i] = cfg.get_value("hand", "base_%d" % (i + 2), USUAL)
		center[i] = cfg.get_value("hand", "center_%d" % (i + 2), base[i])
		loose[i] = cfg.get_value("hand", "loose_%d" % (i + 2), 0.0)
	recent = [[], []]

static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("hand", "learned", learned)
	cfg.set_value("hand", "wins", wins)
	for i in 2:
		cfg.set_value("hand", "base_%d" % (i + 2), base[i])
		cfg.set_value("hand", "center_%d" % (i + 2), center[i])
		cfg.set_value("hand", "loose_%d" % (i + 2), loose[i])
	cfg.save(SETTINGS)

## Ловушка для удара strike (2 или 3): от скольких до скольких секунд
static func window(strike: int) -> Vector2:
	var i := strike - 2
	var narrowed := minf(float(wins) / Balance.COMBO_WINS, 1.0)
	var half: float = lerpf(Balance.COMBO_WIDE, Balance.COMBO_SPARE[Global.level], narrowed) / 1000.0 + loose[i]
	return Vector2(maxf(center[i] - half, EARLIEST), center[i] + half)

## Что поймал урок
static func learn(seconds: Array, thirds: Array) -> void:
	var gaps := [seconds, thirds]
	for i in 2:
		var known: bool = gaps[i].size() >= ENOUGH
		base[i] = median(gaps[i]) if known else USUAL
		center[i] = base[i]
		loose[i] = clampf(spread(gaps[i]) - STEADY, 0.0, LOOSE) if known else 0.0
	recent = [[], []]
	wins = 0
	learned = true
	save()

## Удар попал в ловушку
static func caught(strike: int, gap: float) -> void:
	var i := strike - 2
	recent[i].append(gap)
	if recent[i].size() > RECENT:
		recent[i].pop_front()
	if recent[i].size() >= RECENT / 2:
		center[i] = clampf(median(recent[i]), base[i] - FOLLOW, base[i] + FOLLOW)
	if strike == 3:
		wins += 1
		if wins % SAVE_EVERY == 0:
			save()

## Сдвинуть середину руками: только из админской панели
static func shift(strike: int, by: float) -> void:
	var i := strike - 2
	base[i] = clampf(base[i] + by, 0.1, 0.8)
	center[i] = base[i]
	recent[i].clear()
	save()

static func forget() -> void:
	learn([], [])
	learned = false
	save()

static func median(values: Array) -> float:
	var row := values.duplicate()
	row.sort()
	return (row[(row.size() - 1) / 2] + row[row.size() / 2]) / 2.0

## На сколько нажатия гуляют в обе стороны. Одно самое странное не в счёт
static func spread(values: Array) -> float:
	var middle := median(values)
	var row := values.duplicate()
	row.sort_custom(func(a, b): return absf(a - middle) < absf(b - middle))
	if row.size() > ENOUGH:
		row.pop_back()
	return (row.max() - row.min()) / 2.0
