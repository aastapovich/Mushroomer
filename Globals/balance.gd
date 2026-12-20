class_name Balance
extends RefCounted
## Настройки сложности, лавки и доходов: всё, что хочется подкрутить, лежит здесь.
## Поменяй число и запусти игру — цены, надписи и подсказки пересчитаются сами.

# ── Сложность игры ───────────────────────────────────────────────────────────
# В каждой строке три числа: лёгкий, средний, сложный уровень
const DIFFICULTY := {
	# Общий коэффициент: умножает сразу пять строк под ним. 1.2 — враги на 20% сильнее
	"enemies":         [1.0, 1.0, 1.0],
	"skeleton_damage": [1.0, 2.0, 2.25],   # урон скелетов герою и лавке
	"king_damage":     [0.6, 0.8, 1.0],    # урон Короля
	"boss":            [0.8, 1.0, 1.15],   # здоровье домов монстров и Короля
	"mushroom_health": [150, 200, 250],    # здоровье гриба в первый день…
	"mushroom_growth": [5, 10, 15],        # …и сколько прибавляется каждый следующий
	# Общий коэффициент на эти строки не действует
	"wave":            [0.7, 1.0, 1.1],    # сколько скелетов приходит ночью
	"price":           [0.8, 1.0, 1.2],    # цены улучшений и ремонта
}
const SLOW_AFTER_DAY := 6   ## После этого дня враги крепнут и прибывают медленнее
const SLOW_GROWTH := 0.5    ## Во сколько раз медленнее (1.0 — как раньше, 0.0 — больше не растут)

# ── Улучшения ────────────────────────────────────────────────────────────────
# step — шаг: сколько прибавляет один уровень
# gold или bones — цена 1-го, 2-го… 5-го уровня на средней сложности
# red — сколько к ней красных алмазов
const UPGRADES := {
	# Оружие
	"sword":    {"step": 5,    "gold":  [40, 110, 220, 370, 560], "red": [0, 0, 0, 1, 2]},  # урон палки
	"basket":   {"step": 1,    "gold":  [40, 90, 170, 270, 400],  "red": [0, 0, 0, 1, 2]},  # шаров в броске
	"reach":    {"step": 0.12, "bones": [40, 70, 120, 190, 280],  "red": [0, 0, 0, 1, 2]},  # дальность броска: 0.12 — это +12%
	# Умения
	"magnet":   {"step": 2.0,  "gold":  [40, 80, 140, 210, 300],  "red": [0, 0, 0, 1, 2]},  # секунд магнита
	"vitality": {"step": 20,   "bones": [50, 100, 170, 270, 400], "red": [0, 0, 0, 1, 2]},  # здоровье героя
	"slide":    {"step": 0.1,  "bones": [40, 80, 140, 220, 320],  "red": [0, 0, 0, 1, 2]},  # доля здоровья скелета, которую отнимает подкат
	# Лавка
	"walls":    {"step": 250,  "bones": [60, 120, 210, 330, 480], "red": [0, 0, 0, 1, 2]},  # здоровье лавки
}
const SIEGES_FOR_LEVEL := [0, 2, 4, 6, 8]   ## Сколько осад надо отбить, чтобы открылся 1-й, 2-й… уровень
const PRICE_ROUND := 5                      ## До скольких округляются цены улучшений и ремонта

# ── Разовые покупки ──────────────────────────────────────────────────────────
const DIAMOND := {"gold": 10}    ## Синий алмаз
const CHARGE := {"red": 1}       ## Запасной заряд лазера
const LIFE := {"red": 2}         ## Жизнь герою
const REPAIR_HEALTH := 200       ## Сколько здоровья возвращает лавке один ремонт
const REPAIR_BONES := 25         ## Сколько костей он стоит…
const REPAIR_BONES_PER_DAY := 3  ## …и на сколько дорожает каждый день
const MAX_SPARE_CHARGES := 3
const BALL_DIAMONDS := 1         ## Синих алмазов за каждый шар в броске

# ── Обмен: открывается в лавке после победы над войском Короля ──────────────
# Курс нарочно невыгодный: со скелета падает 5 костей и 2 золота, а здесь 50 костей — 10 золота
const EXCHANGE_GOLD := {"bones": 50}   ## Столько костей…
const EXCHANGE_GOLD_GETS := 10         ## …меняется на столько золота
const EXCHANGE_RED := {"bones": 300}   ## А столько — на один красный алмаз

# ── Лавка ────────────────────────────────────────────────────────────────────
const SHOP_HEALTH := 500         ## Здоровье лавки в первый день
const SHOP_PER_SIEGE := 150      ## На сколько крепче она после каждой отбитой осады

# ── Доходы ───────────────────────────────────────────────────────────────────
const SKELETON_BONES := 5        ## Костей за скелета
const SIEGE_GOLD := 20           ## Золота за отбитую осаду, умножается на номер ночи
const SIEGE_DIAMONDS := 2
const SIEGE_RED := 1
const HOUSE_GOLD := 30           ## За Дом монстров и за логово
const HOUSE_DIAMONDS := 5
const HOUSE_RED := 3
const LAIR_RED := 5              ## Красных алмазов за логово Короля


const MAX_LEVEL := 5

const TOUGHER := ["skeleton_damage", "king_damage", "boss", "mushroom_health", "mushroom_growth"]  # на что действует "enemies"

## Число из таблицы DIFFICULTY для выбранного уровня сложности
static func difficulty(id: String) -> float:
	var value: float = DIFFICULTY[id][Global.level]
	return value * DIFFICULTY["enemies"][Global.level] if id in TOUGHER else value

static func step(id: String) -> Variant:
	return UPGRADES[id]["step"]

## Цена товара: {"gold": 370, "red": 1}. level — сколько уровней улучшения уже куплено
static func cost(id: String, level: int = 0) -> Dictionary:
	match id:
		"diamond": return DIAMOND
		"charge": return CHARGE
		"life": return LIFE
		"repair": return {"bones": _scaled(REPAIR_BONES + REPAIR_BONES_PER_DAY * Global.day)}
		"bones_gold": return EXCHANGE_GOLD
		"bones_red": return EXCHANGE_RED
	var price := {}
	for money in ["gold", "bones"]:
		if UPGRADES[id].has(money):
			price[money] = _scaled(UPGRADES[id][money][mini(level, MAX_LEVEL - 1)])
	var red: int = UPGRADES[id]["red"][mini(level, MAX_LEVEL - 1)]
	if red > 0:
		price["red"] = red
	return price

static func _scaled(price: float) -> int:
	return maxi(roundi(price * difficulty("price") / PRICE_ROUND) * PRICE_ROUND, PRICE_ROUND)

## До какого уровня можно улучшать, отбив столько осад
static func open_level(sieges: int) -> int:
	return SIEGES_FOR_LEVEL.filter(func(need): return need <= sieges).size()
