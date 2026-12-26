class_name OddNights
extends Node
## Погода и чудеса второго уровня. Числа — в Globals/balance.gd.
## Погода просто для красоты: через вечер дождь с зарницами, а наутро после него туман, к полудню расходится.
## Особенная ночь — раз в три дня, с четвёртого: гроза с молниями в землю или густой туман, где видны только глаза.
## Огненный цветок зацветает перед закатом: всем — раз в три-четыре дня, а кому туго — чаще, но не два дня подряд.
## Ещё его можно полить в лавке за кости: зацветёт в ближайший раз. Не успел добежать — полив пропал.

enum Kind {NONE, FERN, STORM, FOG, RAIN, MIST}   # последние два — просто погода

const FIRST_DAY := 4
const EVERY := 3
const FERN_FIRST := 3
const FERN_EVERY := Vector2i(3, 4)
const FERN_HELPS_FROM := 2     # с этого дня выручает того, кому туго
const FERN_NEEDS := 25.0       # до волны осталось меньше — сегодня уже не добежать
const RAIN_FIRST := 2
const RAIN_TIME := Vector2(60.0, 125.0)
const RAIN_POWER := Vector2(0.6, 1.0)
const MIST_TIME := 36.0        # густой с рассвета почти до полудня…
const MIST_GOES := 20.0        # …и столько рассеивается
const MIST_POWER := 0.8
const TO_SHOP := 520.0         # отсюда слышно лавочника
const SAYS := {
	Kind.FERN: "Лавочник шепчет:\nв лесу нынче что-то зацветёт",
	Kind.STORM: "Лавочник ворчит:\nкости ломит, быть грозе",
	Kind.FOG: "Лавочник ёжится:\nс болота тянет сыростью",
}
const SAYS_POOR := "Лавочник вздыхает:\nтуго тебе, но лес нынче поможет"
const SAYS_WET := "Лавочник кивает:\nне зря поливали, вот-вот зацветёт"

var game: Node                 # swamp.gd
var quiet: bool = false        ## ничего не присылать (роботы)
var kind: int = Kind.NONE      ## какая ночь сейчас особенная
var night: Node = null         ## и кто этим занят: StormNight или NightFog
var fern: FernFlower = null
var rain: StormNight = null
var mist: NightFog = null
var _next_day: int = FIRST_DAY
var _bag: Array = []           # каких ночей ещё не было
var _day: int = 0              # в какой день началась
var _next_fern: int = FERN_FIRST
var _fern_day: int = -9        # когда цвёл в последний раз
var _asked: int = 0            # в какой день смотрели, не туго ли
var watered: bool = false      ## полит и ждёт
var waterings: int = 0         ## сколько раз поливали: каждый следующий дороже
var _by_water: bool = false    # нынешний цветёт от полива
var _wet_day: int = -9         # когда вечером лило
var _sky_day: int = 0          # в какой вечер погоду уже решили
var _mist_day: int = 0
var _rain_left: float = 0.0
var _mist_left: float = 0.0
var _words: Array = []         # что скажет лавочник: [слова, через сколько, пока это правда]

func _process(delta: float) -> void:
	if quiet or game.cutscene or game.chasing or game._defeated:
		return
	var evening: bool = game.state == game.NIGHT
	if kind != Kind.NONE and (game.state == game.DAY or game.current_day != _day):   # рассвело
		finish()
	elif kind == Kind.NONE and evening and game.current_day >= _next_day and not game.boss_fight():
		begin(_draw_lot())
	_watch_fern()
	_watch_rain(delta, evening or game.deep_night())
	_watch_mist(delta)
	_speak(delta)

# ─── Особенные ночи ──────────────────────────────────────────────────────────

func _draw_lot() -> int:
	if _bag.is_empty():
		_bag = [Kind.STORM, Kind.FOG]
		_bag.shuffle()
	return _bag[0]

func begin(what: int, come: float = 14.0) -> void:
	finish()
	kind = what
	_day = game.current_day
	_bag.erase(what)
	_next_day = game.current_day + EVERY
	night = StormNight.new() if kind == Kind.STORM else NightFog.new()
	night.game = game
	night.come = come
	game.add_child(night)
	if kind == Kind.STORM:
		_wet_day = _day
	_sky_day = _day                    # своей погоды сегодня хватит
	_end_weather()
	_say(SAYS[kind], func(): return kind == what and game.state == game.NIGHT)

func finish() -> void:
	if is_instance_valid(night):
		night.on = false               # отгремит или рассеется само
	night = null
	kind = Kind.NONE

## Сколько скелетов идёт к лавке
func wave() -> float:
	return Balance.FOG_WAVE if kind == Kind.FOG else 1.0

# ─── Огненный цветок ─────────────────────────────────────────────────────────

func _watch_fern() -> void:
	var day: int = game.current_day
	if is_instance_valid(fern):
		if game.state == game.DAY or day != _fern_day:
			fern.on = false        # догорит само
			fern = null
		return
	if game.state != game.EVENING or _asked == day or game.boss_fight() or game.siege_in() < FERN_NEEDS:
		return
	_asked = day
	_by_water = false
	if day >= _next_fern:
		grow_fern()                # полив подождёт до другого раза
	elif watered:
		watered = false
		grow_fern(true)
		_by_water = true
		_words.clear()
		_say(SAYS_WET, func(): return is_instance_valid(fern) and fern.state == FernFlower.BUD)
	elif day >= FERN_HELPS_FROM and day - _fern_day >= 2 and hard_up():
		grow_fern(true)

## Цветок уже хоть раз зацветал: пора предлагать полив
func fern_known() -> bool:
	return _fern_day > -9 or waterings > 0

## Лавочник полил куст
func water() -> void:
	watered = true
	waterings += 1

## help — цветок не по очереди, а на выручку или от полива: золота столько же, красный алмаз один
func grow_fern(help: bool = false) -> void:
	_fern_day = game.current_day
	_next_fern = maxi(_next_fern, _fern_day + 2) if help else _fern_day + randi_range(FERN_EVERY.x, FERN_EVERY.y)
	fern = FernFlower.new()
	fern.game = game
	fern.red = 1 if help else Balance.FERN_RED
	var house: Node = game.get_node("House")
	house.add_child(fern)
	house.move_child(fern, 0)          # позади домов и героя
	var bush := fern
	_say(SAYS_POOR if help else SAYS[Kind.FERN], func(): return is_instance_valid(bush) and bush.state == FernFlower.BUD)

## Туго: прокачан хуже, чем бывает к этому дню (золото в кармане тоже в счёт), жизни кончаются или лавка еле стоит.
## Потратился на улучшения — это не бедность: они посчитаны
func hard_up() -> bool:
	var levels: int = game.upgrades.values().reduce(func(sum, level): return sum + level, 0)
	var have: float = levels + game.get_node("UI/HUD").gold_count / 90.0
	var usual: float = 8.0 + 2.6 * mini(game.current_day - 1, 9)
	var shop: Node = Signals.shop
	return have < usual * Balance.FERN_POOR or game.player.lives <= 1 or shop.health < shop.max_value_health * 0.45

## Строка вверху экрана; пусто — обычная
func goal() -> String:
	return "Огненный цветок долго не горит" if is_instance_valid(fern) and fern.state == FernFlower.OPEN else ""

# ─── Погода ──────────────────────────────────────────────────────────────────

func _watch_rain(delta: float, dark: bool) -> void:
	var day: int = game.current_day
	if is_instance_valid(rain):
		_rain_left -= delta
		if _rain_left <= 0.0 or game.state == game.DAY:
			rain.on = false
			rain = null
	elif dark and kind == Kind.NONE and _sky_day != day and not game.boss_fight():
		_sky_day = day
		if day >= RAIN_FIRST and (day - _wet_day >= 2 or day == _wet_day):
			_wet_day = day
			start_rain(randf_range(RAIN_TIME.x, RAIN_TIME.y))

func start_rain(long: float, come: float = 14.0) -> void:
	rain = StormNight.new()
	rain.game = game
	rain.mild = true
	rain.full = randf_range(RAIN_POWER.x, RAIN_POWER.y)
	rain.come = come
	_rain_left = long
	game.add_child(rain)

func _watch_mist(delta: float) -> void:
	if is_instance_valid(mist):
		_mist_left -= delta
		if _mist_left <= 0.0:
			mist.on = false
			mist = null
	elif game.state == game.DAY and _mist_day != game.current_day:
		_mist_day = game.current_day
		if _wet_day == game.current_day - 1 and not game.boss_fight():
			start_mist(MIST_TIME)

func start_mist(long: float, come: float = 7.0) -> void:
	mist = NightFog.new()
	mist.game = game
	mist.come = come
	mist.goes = MIST_GOES
	mist.full = MIST_POWER
	mist.dawn = 1.0
	_mist_left = long
	game.add_child(mist)

func _end_weather() -> void:
	_rain_left = 0.0
	_mist_left = 0.0

func rains() -> bool:
	return [night, rain].any(func(sky): return is_instance_valid(sky) and sky is StormNight and sky.power > 0.25)

# ─── Намёки лавочника ────────────────────────────────────────────────────────

func _say(what: String, still: Callable) -> void:
	_words.append([what, 3.0, still])

func _speak(delta: float) -> void:
	if _words.is_empty():
		return
	var word: Array = _words[0]
	word[1] -= delta
	if not word[2].call():
		_words.pop_front()
	elif word[1] <= 0.0 and absf(game.player.global_position.x - Signals.shop.global_position.x) < TO_SHOP and game.shop_open():
		_words.pop_front()
		game._show_siege_text(word[0])

# ─── Проба и сохранение ──────────────────────────────────────────────────────

## Для пробы: прямо сейчас
func try_now(what: int) -> void:
	match what:
		Kind.RAIN:
			if not is_instance_valid(rain) and kind != Kind.STORM:
				start_rain(60.0, 3.0)
			return
		Kind.MIST:
			if not is_instance_valid(mist) and kind != Kind.FOG:
				start_mist(25.0, 3.0)
			return
		Kind.FERN:
			if is_instance_valid(fern):
				fern.on = false
			grow_fern()
			fern.opens_in = 5.0
		_:
			begin(what, 3.0)
	_words.clear()
	if not game.deep_night():
		game.state = game.NIGHT        # и из минуты перед первым рассветом
		game.skip_to_night()

# Загрузка начинает день заново, и всё будет то же. Только если клад уже взят, второй раз его не будет
func save(cfg: ConfigFile) -> void:
	var today: int = game.current_day
	var again: bool = kind != Kind.NONE and _day == today
	var blooms: bool = _fern_day == today and is_instance_valid(fern) and fern.state != FernFlower.PICKED
	cfg.set_value("nights", "next_day", _day if again else _next_day)
	cfg.set_value("nights", "bag", [kind] + _bag if again else _bag)
	cfg.set_value("nights", "next_fern", today if blooms and not _by_water else _next_fern)
	cfg.set_value("nights", "watered", watered or blooms and _by_water)
	cfg.set_value("nights", "waterings", waterings)
	cfg.set_value("nights", "fern_day", today - 2 if blooms else _fern_day)
	cfg.set_value("nights", "wet_day", _wet_day)

func restore(cfg: ConfigFile) -> void:
	_next_day = cfg.get_value("nights", "next_day", FIRST_DAY)
	_bag = cfg.get_value("nights", "bag", []).filter(func(what): return what in [Kind.STORM, Kind.FOG])   # раньше тут бывал и цветок
	_next_fern = cfg.get_value("nights", "next_fern", maxi(FERN_FIRST, game.current_day))
	_fern_day = cfg.get_value("nights", "fern_day", -9)
	_wet_day = cfg.get_value("nights", "wet_day", -9)
	watered = cfg.get_value("nights", "watered", false)
	waterings = cfg.get_value("nights", "waterings", 0)
