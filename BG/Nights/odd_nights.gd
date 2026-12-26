class_name OddNights
extends Node
## Особенные ночи второго уровня: цветёт папоротник, гроза или туман. Первая — на четвёртый день, дальше раз в три дня.
## Сначала каждая по разу, в случайном порядке. С вечера — только намёк от лавочника. Числа — в Globals/balance.gd.

enum Kind {NONE, FERN, STORM, FOG}

const FIRST_DAY := 4
const EVERY := 3
const TO_SHOP := 520.0         # отсюда слышно лавочника
const SAYS := {
	Kind.FERN: "Лавочник шепчет:\nв лесу нынче что-то зацветёт",
	Kind.STORM: "Лавочник ворчит:\nкости ломит, быть грозе",
	Kind.FOG: "Лавочник ёжится:\nс болота тянет сыростью",
}

var game: Node                 # swamp.gd
var kind: int = Kind.NONE      ## что сейчас
var night: Node = null         ## и кто этим занят: FernFlower, StormNight или NightFog
var _next_day: int = FIRST_DAY
var _bag: Array = []           # каких ночей ещё не было
var _day: int = 0              # в какой день началась
var _picked: bool = false      # цветок уже сорван: второго такого клада нет до следующего круга
var _said: bool = true
var _say_in: float = 0.0

func _process(delta: float) -> void:
	if game.cutscene or game.chasing or game._defeated:
		return
	var evening: bool = game.state == game.NIGHT
	if kind == Kind.NONE:
		# цветок раскрывается ещё до заката, гроза и туман приходят вечером
		if game.current_day >= _next_day and not game.boss_fight() and (evening or game.state == game.EVENING and _draw_lot() == Kind.FERN):
			begin(_draw_lot())
		return
	if kind == Kind.FERN and is_instance_valid(night) and night.state == FernFlower.PICKED:
		_picked = true
	if game.state == game.DAY or game.current_day != _day:   # рассвело
		finish()
		return
	_say_in -= delta
	if not _said and _say_in <= 0.0 and absf(game.player.global_position.x - Signals.shop.global_position.x) < TO_SHOP and game.shop_open():
		_said = true
		if evening or game.state == game.EVENING:
			game._show_siege_text(SAYS[kind])

# Кто не успел к цветку, встретит его снова раньше других ночей
func _draw_lot() -> int:
	if _bag.is_empty():
		_bag = [Kind.FERN, Kind.STORM, Kind.FOG]
		_bag.shuffle()
		if not _picked and _next_day > FIRST_DAY:
			_bag.erase(Kind.FERN)
			_bag.push_front(Kind.FERN)
		_picked = false
	return _bag[0]

func begin(what: int, come: float = 14.0) -> void:
	finish()
	kind = what
	_day = game.current_day
	_bag.erase(what)
	_next_day = game.current_day + EVERY
	_said = false
	_say_in = 3.0
	match kind:
		Kind.FERN: night = FernFlower.new()
		Kind.STORM: night = StormNight.new()
		Kind.FOG: night = NightFog.new()
	night.game = game
	night.come = come
	if kind == Kind.FERN:
		var house: Node = game.get_node("House")
		house.add_child(night)
		house.move_child(night, 0)     # позади домов и героя
	else:
		game.add_child(night)

func finish() -> void:
	if is_instance_valid(night):
		night.on = false               # догорит, отгремит или рассеется само
	night = null
	kind = Kind.NONE

## Для пробы: такая ночь прямо сейчас
func try_now(what: int) -> void:
	begin(what, 3.0)
	_said = true
	if what == Kind.FERN:
		night.opens_in = 5.0
	if not game.deep_night():
		game.state = game.NIGHT        # и из минуты перед первым рассветом
		game.skip_to_night()

## Сколько скелетов идёт к лавке
func wave() -> float:
	return Balance.FOG_WAVE if kind == Kind.FOG else 1.0

## Строка вверху экрана; пусто — обычная
func goal() -> String:
	if kind == Kind.FERN and is_instance_valid(night) and night.state == FernFlower.OPEN:
		return "Огненный цветок долго не горит"
	return ""

# Загрузка начинает день заново, и ночь будет та же. Только если клад уже взят, второй раз его не будет
func save(cfg: ConfigFile) -> void:
	var again: bool = kind != Kind.NONE and _day == game.current_day and not (kind == Kind.FERN and _picked)
	cfg.set_value("nights", "next_day", _day if again else _next_day)
	cfg.set_value("nights", "bag", [kind] + _bag if again else _bag)
	cfg.set_value("nights", "picked", _picked)

func restore(cfg: ConfigFile) -> void:
	_next_day = cfg.get_value("nights", "next_day", FIRST_DAY)
	_bag = cfg.get_value("nights", "bag", [])
	_picked = cfg.get_value("nights", "picked", false)
