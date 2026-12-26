class_name Balance
extends RefCounted
## Настройки сложности, лавки и доходов: всё, что хочется подкрутить, лежит здесь.
## Поменяй число и запусти игру — цены, надписи и подсказки пересчитаются сами.
## static var, а не const, — числа, которые можно менять и в админской панели (tuning.gd). Правятся здесь так же.

# ── Сложность игры ───────────────────────────────────────────────────────────
# В каждой строке три числа: лёгкий, средний, сложный уровень
static var DIFFICULTY := {
	# Общий коэффициент: умножает сразу пять строк под ним. 1.2 — враги на 20% сильнее
	"enemies":         [1.0, 1.0, 1.0],
	"skeleton_damage": [1.0, 2.0, 2.25],   # урон скелетов герою и лавке
	"king_damage":     [0.6, 0.8, 1.0],    # урон Короля
	"boss":            [0.8, 1.0, 1.15],   # здоровье домов монстров и Короля
	"mushroom_health": [225, 300, 375],    # здоровье гриба в первый день…
	"mushroom_growth": [5, 10, 15],        # …и сколько прибавляется каждый следующий
	# Общий коэффициент на эти строки не действует
	"wave":            [0.7, 1.0, 1.1],    # сколько скелетов приходит ночью
	"price":           [0.8, 1.0, 1.2],    # цены улучшений и ремонта
}
static var SLOW_AFTER_DAY := 6   ## После этого дня враги крепнут и прибывают медленнее
const SLOW_GROWTH := 0.5    ## Во сколько раз медленнее (1.0 — как раньше, 0.0 — больше не растут)

# ── Серия ударов палкой ──────────────────────────────────────────────────────
# Второй и третий удар выходят, если нажать вовремя: вокруг привычной паузы игрока (Player/hand.gd)
static var COMBO_SPARE := [80, 55, 40]   ## На сколько можно промахнуться, тысячных секунды: лёгкий, средний, сложный уровень
static var COMBO_WIDE := 100             ## И сразу после урока, на любом уровне
static var STICK_BIG := 1.67             ## Во столько раз палка больнее грибу, домам и боссам, чем скелету
static var COMBO_WINS := 30              ## За сколько удачных серий второе число станет первым

# ── Улучшения ────────────────────────────────────────────────────────────────
# step — сколько прибавляет 1-й, 2-й… 5-й уровень
# gold или bones — цена 1-го, 2-го… 5-го уровня на средней сложности
# red — сколько к ней красных алмазов
const UPGRADES := {
	# Оружие
	"sword":    {"step": [5, 5, 5, 5, 5],                "gold":  [40, 110, 220, 370, 560], "red": [0, 0, 0, 1, 2]},  # урон палки
	"basket":   {"step": [1, 1, 1, 1, 1],                "gold":  [40, 90, 170, 270, 400],  "red": [0, 0, 0, 1, 2]},  # шаров в броске
	"reach":    {"step": [0.12, 0.12, 0.12, 0.12, 0.12], "bones": [40, 70, 120, 190, 280],  "red": [0, 0, 0, 1, 2]},  # дальность броска: 0.12 — это +12%
	"lightning": {"step": [0.05, 0.05, 0.05, 0.05, 0.05], "gold": [60, 130, 240, 390, 580], "red": [0, 0, 0, 1, 2]},  # урон молнии: 0.05 — это +5% здоровья врага
	# Умения
	"magnet":   {"step": [2.0, 2.0, 3.0, 3.0, 4.0],      "gold":  [40, 40, 60, 80, 100],    "red": [0, 0, 0, 1, 2]},  # секунд магнита
	"vitality": {"step": [20, 20, 20, 20, 20],           "bones": [50, 100, 170, 270, 400], "red": [0, 0, 0, 1, 2]},  # здоровье героя
	"slide":    {"step": [0.1, 0.1, 0.1, 0.1, 0.1],      "bones": [40, 80, 140, 220, 320],  "red": [0, 0, 0, 1, 2]},  # доля здоровья скелета, которую отнимает подкат
	# Лавка
	"walls":    {"step": [200, 200, 200, 200, 200],      "bones": [60, 120, 210, 330, 480], "red": [0, 0, 0, 1, 2]},  # здоровье лавки
}
static var SIEGES_FOR_LEVEL := [0, 2, 4, 6, 8]   ## Сколько осад надо отбить, чтобы открылся 1-й, 2-й… уровень
const PRICE_ROUND := 5                      ## До скольких округляются цены улучшений и ремонта

# ── Разовые покупки ──────────────────────────────────────────────────────────
static var DIAMOND := {"gold": 10}    ## Синий алмаз: нужен только для броска…
static var DIAMOND_PER_BASKET := 5    ## …и дорожает на столько золота с каждым уровнем «Большой корзины»
static var CHARGE := {"red": 1}       ## Запасной заряд лазера
static var LIFE := {"red": 2}         ## Жизнь герою
static var REPAIR_HEALTH := 200       ## Сколько здоровья возвращает лавке один ремонт
static var REPAIR_BONES := 25         ## Сколько костей он стоит…
static var REPAIR_BONES_PER_DAY := 3  ## …и на сколько дорожает каждый день
static var MAX_SPARE_CHARGES := 3
static var THROW_DIAMONDS := 1        ## Синих алмазов за бросок, сколько бы шаров ни вылетело

# ── Обмен: открывается в лавке после победы над войском Короля ──────────────
# Курс нарочно невыгодный: со скелета падает 5 костей и 2 золота, а здесь 50 костей — 10 золота
static var EXCHANGE_GOLD := {"bones": 50}   ## Столько костей…
static var EXCHANGE_GOLD_GETS := 10         ## …меняется на столько золота
static var EXCHANGE_RED := {"bones": 300}   ## А столько — на один красный алмаз

# ── Лавка ────────────────────────────────────────────────────────────────────
static var SHOP_HEALTH := 400         ## Здоровье лавки в первый день
static var SHOP_PER_SIEGE := 150      ## На сколько крепче она после каждой отбитой осады

# ── Доходы ───────────────────────────────────────────────────────────────────
static var SKELETON_BONES := 5        ## Костей за скелета
static var SIEGE_GOLD := 20           ## Золота за отбитую осаду, умножается на номер ночи
static var SIEGE_DIAMONDS := 2
static var SIEGE_RED := 1
static var HOUSE_GOLD := 30           ## За Дом монстров и за логово
static var HOUSE_DIAMONDS := 5
static var HOUSE_RED := 3
static var LAIR_RED := 5              ## Красных алмазов за логово Короля
# Второй уровень: сколько враги дают сверх обычного, чтобы успеть прокачаться до терема (swamp.gd)
static var SWAMP_SKELETON_GOLD := 1
static var SWAMP_SKELETON_BONES := 2
static var SWAMP_MUSHROOM_GOLD := 4
static var SWAMP_MUSHROOM_DIAMONDS := 1
static var SWAMP_MUSHROOM_REST := 8   ## Гриб в лесу у болота вырастает заново позже обычного на столько секунд
static var SWAMP_KIKIMORA_GOLD := 2   ## Своих монет у кикиморы за удар (на первые три удара)
static var CROW_GOLD := 4             ## Монет сыплется из сбитой вороны
static var HATLESS_DAMAGE := 1.2      ## Без шляпы удары больнее во столько раз
# Утренние грибы (Building/morning_treat.gd): во сколько раз что меняется до следующего утра
static var MUSHROOM_STICK := 1.33     ## Красный: удар палкой
static var MUSHROOM_HEALTH := 0.8     ## и здоровье
static var MUSHROOM_LIGHTNING := 0.5  ## Синий: отдых между молниями
static var MUSHROOM_PACE := 0.9       ## и скорость
static var MUSHROOM_GOLD := 2         ## Золотой: монет с врагов
static var MUSHROOM_WAVE := 1.33      ## и скелетов ночью
static var HUT_KICK := 15             ## Избушка: урон от пинка…
static var HUT_KICK_GROWS := 5        ## …и сколько прибавляет каждое улучшение стен
static var HUT_KICK_REST := 3.6       ## и секунд между пинками
static var HUT_FOOD := 50             ## Гриб для лавки: сыта до утра, костей…
static var HUT_FOOD_PER_DAY := 5      ## …и на сколько дорожает каждый день
# Лавка второго уровня отбивается сама, если её сильно бьют (Building/hut_kick.gd)
static var HUT_PATIENCE := 0.15       ## Какую долю здоровья надо снять за 8 секунд, чтобы рассердилась
static var HUT_ANGRY := 15            ## Сколько секунд отбивается
static var HUT_ANGRY_REST := 2.4      ## Секунд между пинками, пока сердится
static var HUT_TIRED := 60            ## Сколько секунд потом отдыхает
# Особенные ночи (BG/Nights)
static var FERN_GOLD := 90            ## Клад под папоротником: золото…
static var FERN_RED := 2              ## …и красные алмазы. Цветёт раз в 3–4 дня
static var WATER_BONES := 60          ## Полить папоротник в лавке, костей…
static var WATER_MORE := 20           ## …и на сколько дорожает каждый следующий полив
static var FERN_POOR := 0.8           ## Прокачан слабее этой доли обычного — цветок приходит чаще
static var FERN_SPARE := 4            ## Сколько секунд цветок ещё ждёт того, кто замешкался
static var STORM_HERO := 25           ## Молния с неба: урон герою
static var STORM_BOSS := 100          ## и боссу. Скелета убивает сразу
static var FOG_WAVE := 0.65           ## Туман: сколько скелетов приходит от обычного


const MAX_LEVEL := 5

const TOUGHER := ["skeleton_damage", "king_damage", "boss", "mushroom_health", "mushroom_growth"]  # на что действует "enemies"

## Число из таблицы DIFFICULTY для выбранного уровня сложности
static func difficulty(id: String) -> float:
	var value: float = DIFFICULTY[id][Global.level]
	return value * DIFFICULTY["enemies"][Global.level] if id in TOUGHER else value

## Сколько прибавит следующий уровень, если level уже куплено
static func step(id: String, level: int = 0) -> Variant:
	return _numbers(id, "step")[mini(level, MAX_LEVEL - 1)]

## Сколько прибавили все купленные уровни вместе
static func gain(id: String, level: int) -> Variant:
	return _numbers(id, "step").slice(0, level).reduce(func(sum, n): return sum + n, 0)

# Список из UPGRADES или тот, что автор вписал в админской панели
static func _numbers(id: String, kind: String) -> Array:
	var tuned := "up.%s.%s" % [id, "price" if kind in ["gold", "bones"] else kind]
	if not Tuning.edits.has(tuned):
		return UPGRADES[id][kind]
	var numbers: Array = Tuning.edits[tuned]
	return numbers.map(func(n): return n / 100.0) if tuned in Tuning.PERCENT else numbers

## Цена товара: {"gold": 370, "red": 1}. level — сколько уровней улучшения уже куплено, для алмаза — уровень корзины
static func cost(id: String, level: int = 0) -> Dictionary:
	match id:
		"diamond": return {"gold": DIAMOND["gold"] + DIAMOND_PER_BASKET * level}
		"charge": return CHARGE
		"life": return LIFE
		"feed": return {"bones": _scaled(HUT_FOOD + HUT_FOOD_PER_DAY * Global.day)}
		"water": return {"bones": _scaled(WATER_BONES + WATER_MORE * level)}
		"repair": return {"bones": _scaled(REPAIR_BONES + REPAIR_BONES_PER_DAY * Global.day)}
		"bones_gold": return EXCHANGE_GOLD
		"bones_red": return EXCHANGE_RED
	var price := {}
	for money in ["gold", "bones"]:
		if UPGRADES[id].has(money):
			price[money] = _scaled(_numbers(id, money)[mini(level, MAX_LEVEL - 1)])
	var red: int = _numbers(id, "red")[mini(level, MAX_LEVEL - 1)]
	if red > 0:
		price["red"] = red
	return price

static func _scaled(price: float) -> int:
	return maxi(roundi(price * difficulty("price") / PRICE_ROUND) * PRICE_ROUND, PRICE_ROUND)

## До какого уровня можно улучшать, отбив столько осад
static func open_level(sieges: int) -> int:
	return SIEGES_FOR_LEVEL.filter(func(need): return need <= sieges).size()
