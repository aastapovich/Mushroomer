class_name TradeScreen
extends CanvasLayer
## Торговля в лавке. Открывается на F рядом с лавкой, игра при этом на паузе.
## Товары разложены по вкладкам; новый товар — строчка в GOODS с нужной вкладкой.
## Цены и шаг улучшений — в Globals/balance.gd.

signal closed

const ICONS := {"gold": "💰", "bones": "🦴", "diamond": "💎", "red": "♦️"}

# Вкладка тускнеет, когда в ней нечего купить
const TABS := [["hero", "❤ Умения"], ["weapon", "⚔ Оружие"], ["shop", "🏠 Лавка"]]

# tab — вкладка; вместо %d подставляется шаг улучшения
const GOODS := [
	{"id": "vitality", "tab": "hero",   "text": "❤ Костяной отвар: +%d к здоровью"},
	{"id": "slide",    "tab": "hero",   "text": "👢 Сильный подкат: +%d%% урона"},
	{"id": "magnet",   "tab": "hero",   "text": "🧲 Сильный магнит: +%d сек"},
	{"id": "life",     "tab": "hero",   "text": "💖 Жизнь герою: +1"},
	{"id": "mushrooms", "tab": "hero",  "text": "🍄 Гриб на сегодня"},
	{"id": "sword",    "tab": "weapon", "text": "⚔ Крепкая палка: +%d к урону"},
	{"id": "basket",   "tab": "weapon", "text": "🧺 Большая корзина: шаров +%d"},
	{"id": "reach",    "tab": "weapon", "text": "🎯 Дальний бросок: +%d%%"},
	{"id": "lightning", "tab": "weapon", "text": "⚡ Сильная молния: +%d%% урона"},
	{"id": "diamond",  "tab": "weapon", "text": "💎 Алмаз для броска"},
	{"id": "charge",   "tab": "weapon", "text": "⚡ Запасной заряд лазера"},
	{"id": "walls",    "tab": "shop",   "text": "🏠 Перестроить лавку: +%d"},
	{"id": "repair",   "tab": "shop",   "text": "🔨 Ремонт лавки: +%d"},
	{"id": "feed",     "tab": "shop",   "text": "🍄 Гриб для лавки"},
	{"id": "water",    "tab": "shop",   "text": "💧 Полить папоротник в лесу"},
	{"id": "bones_gold", "tab": "shop", "text": "💰 Обмен костей на золото: +%d"},
	{"id": "bones_red",  "tab": "shop", "text": "♦️ Обмен костей на красный алмаз: +%d"},
]
const ROW := Vector2(720, 50)
const GAP := 7
const HOLD_DELAY := 0.45  # сколько держать пробел, пока покупки не пойдут подряд
const HOLD_STEP := 0.15   # промежуток между покупками подряд

static var _last_tab: String = "hero"   # открывается там, где закрыли

var game: Node
var treat: MorningTreat   # утренние грибы: есть только на болоте
var odd: OddNights        # и папоротник тоже
var hud: GameHUD
var tab: String
var _money_label: WoodLabel
var _about: Label     # что даст выбранный товар
var _filler := Control.new()   # во вкладках разное число досок, а вывеска не должна прыгать
var _buttons := {}    # id -> WoodButton
var _tabs := {}       # вкладка -> WoodButton
var _hold_id: Variant = null  # на каком товаре нажали пробел здесь, в лавке, и держат
var _next_buy := 0.0  # через сколько секунд следующая покупка подряд

func _ready() -> void:
	layer = 9
	treat = game.get("treat")
	odd = game.get("odd")
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var box := Wood.screen(self, "У лавочника", GAP)
	_money_label = WoodLabel.new()
	_money_label.carved = false
	_money_label.letter_size = 26
	_money_label.on_board = true
	_money_label.tint = Wood.CREAM
	box.add_child(_money_label)
	_add_tabs(box)
	for item in GOODS:
		var button := Wood.button(box, _title(item), 25, ROW)
		button.carved = false
		button.sway = false
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS  # покупка при нажатии: отпускание не добавляет лишнюю
		button.pressed.connect(buy.bind(item["id"]))
		button.focus_entered.connect(_show_about.bind(item["id"]))
		button.mouse_entered.connect(button.grab_focus)
		button.set_meta(Sounds.OWN_SOUND, true)  # «Покупка» или «Отказ»
		_buttons[item["id"]] = button
	box.add_child(_filler)
	_about = Wood.text(box, " ", 23)
	Wood.button(box, "Закрыть  [F]", 26, Vector2(230, 46)).pressed.connect(close)
	_refresh()
	if treat and treat.tray_out() and not treat.tasted:
		show_tab("hero", "mushrooms")   # грибы ещё не пробовал: пусть увидит
	else:
		show_tab(_last_tab)

func _add_tabs(box: Node) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	Wood.text(row, "← A", 22, Color(Wood.CREAM, 0.7))
	for pair in TABS:
		var button := Wood.button(row, pair[1], 25, Vector2(196, 48))
		button.sway = false
		button.focus_mode = Control.FOCUS_NONE  # вверх-вниз ходят только по товарам
		button.pressed.connect(show_tab.bind(pair[0]))
		_tabs[pair[0]] = button
	Wood.text(row, "D →", 22, Color(Wood.CREAM, 0.7))

func show_tab(id: String, good := "") -> void:
	tab = id
	_last_tab = id
	for key in _tabs:
		_tabs[key].chosen = key == id
	var first := ""
	var rows := {}
	for item in GOODS:
		if not _is_known(item["id"]):
			_buttons[item["id"]].visible = false
			continue
		rows[item["tab"]] = rows.get(item["tab"], 0) + 1
		_buttons[item["id"]].visible = item["tab"] == id
		if first == "" and item["tab"] == id:
			first = item["id"]
	var missing: int = rows.values().max() - rows[id]
	_filler.visible = missing > 0
	_filler.custom_minimum_size.y = missing * (ROW.y + GAP) - GAP
	_buttons[good if good else first].grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("trade") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("left") or event.is_action_pressed("ui_left"):
		_turn_page(-1)
	elif event.is_action_pressed("right") or event.is_action_pressed("ui_right"):
		_turn_page(1)
	elif event.is_action_pressed("ui_accept"):
		_hold_id = _buttons.find_key(get_viewport().gui_get_focus_owner())  # саму покупку сделает кнопка
		_next_buy = HOLD_DELAY

# Держат пробел — покупаем снова и снова, пока по карману
func _process(delta: float) -> void:
	if _hold_id == null:
		return
	var id: String = _hold_id
	if not Input.is_action_pressed("ui_accept") or get_viewport().gui_get_focus_owner() != _buttons[id]:
		_hold_id = null
		return
	_next_buy -= delta
	if _next_buy > 0.0:
		return
	_next_buy += HOLD_STEP
	if _can_buy(id):
		buy(id)
	else:
		_hold_id = null  # кончились деньги или уровни — молча стоп

func _turn_page(step: int) -> void:
	get_viewport().set_input_as_handled()
	var ids := _tabs.keys()
	show_tab(ids[posmod(ids.find(tab) + step, ids.size())])

func close() -> void:
	closed.emit()
	queue_free()

func buy(id: String) -> void:
	if id == "mushrooms" and _is_available(id):
		close()
		treat.open()   # выбирают на своём экране, у подноса
		return
	var price := _cost(id)   # после покупки следующий уровень стоит уже дороже
	if not _is_available(id) or not hud.pay(price):
		Sounds.ui("Отказ")
		return
	Sounds.ui("Новая_жизнь" if id == "life" and Sounds.has("Новая_жизнь") else "Покупка")
	match id:
		"repair":
			Signals.shop.repair(Balance.REPAIR_HEALTH)
		"diamond":
			Signals.diamond_changed.emit(1)
		"charge":
			game.player.laser_spare += 1
			game.player.notify_laser()
		"life":
			game.player.add_life()
		"feed":
			treat.feed_hut()
		"water":
			odd.water()
		"bones_gold":
			Signals.gold_changed.emit(Balance.EXCHANGE_GOLD_GETS)
		"bones_red":
			Signals.red_changed.emit(1)
		_:
			var levels: Dictionary = game.upgrades.duplicate()
			levels[id] += 1
			game.set_upgrades(levels)
			# Новый запас сразу заполнен
			if id == "vitality":
				game.player.health += Balance.step(id, levels[id] - 1)
				Signals.player_health_changed.emit(game.player.health)
			elif id == "walls":
				Signals.shop.repair(Balance.step(id, levels[id] - 1))
				Signals.shop.visual.celebrate()
				hud.hint("Лавка стала крепче и наряднее 🏠")
	Signals.bought.emit(id, price)
	_refresh()

func _cost(id: String) -> Dictionary:
	if id == "mushrooms":
		return {}   # угощение
	if id == "water":
		return Balance.cost(id, odd.waterings if odd else 0)
	return Balance.cost(id, game.upgrades.get("basket" if id == "diamond" else id, 0))

func _title(item: Dictionary) -> String:
	if not item["text"].contains("%d"):
		return Lang.t(item["text"])
	var step: Variant
	match item["id"]:
		"repair": step = Balance.REPAIR_HEALTH
		"bones_gold": step = Balance.EXCHANGE_GOLD_GETS
		"bones_red": step = 1
		_: step = Balance.step(item["id"], game.upgrades[item["id"]])
	if item["text"].contains("%%"):
		step *= 100.0  # доля — в проценты
	return Lang.t(item["text"]) % roundi(step)

# Сколько осад ещё отбить до следующего уровня; 0 — он уже открыт
func _sieges_left(id: String) -> int:
	if not game.upgrades.has(id) or game.upgrades[id] >= Balance.MAX_LEVEL:
		return 0
	return maxi(Balance.SIEGES_FOR_LEVEL[game.upgrades[id]] - game.sieges_won, 0)

# Есть ли что покупать (деньги не учитываются)
func _is_available(id: String) -> bool:
	if id == "lightning" and not game.player.has_lightning():
		return false  # молния — дар Лунного Шара: пока спит, качать нечего
	if game.upgrades.has(id):
		return game.upgrades[id] < Balance.MAX_LEVEL and _sieges_left(id) == 0
	match id:
		"repair":
			return Signals.shop.health < Signals.shop.max_value_health
		"charge":
			return game.player.laser_unlocked and game.player.laser_spare < Balance.MAX_SPARE_CHARGES
		"life":
			return game.player.lives < game.player.max_lives
		"bones_gold", "bones_red":
			return _exchange_open()
		"mushrooms":
			return treat != null and treat.tray_out()
		"feed":
			return treat != null and not treat.hut_fed
		"water":
			return odd != null and not odd.watered
	return true

# Товар появляется на полке, когда до него дошло дело. Чего ещё не было в игре — о том и не намекаем
func _is_known(id: String) -> bool:
	match id:
		"bones_gold", "bones_red":
			return _exchange_open()
		"mushrooms", "feed":
			return treat != null and game.current_day >= MorningTreat.FIRST_DAY
		"water":
			return odd != null and odd.fern_known()
	return true

# Обмен — только после победы над войском Короля
func _exchange_open() -> bool:
	return game.boss_state == game.Boss.DEFEATED

func _can_buy(id: String) -> bool:
	return _is_available(id) and hud.can_pay(_cost(id))

func _unavailable_text(id: String) -> String:
	var sieges := _sieges_left(id)
	if sieges > 0:
		return Lang.t("ещё %d осада" if sieges == 1 else ("ещё %d осады" if sieges < 5 else "ещё %d осад")) % sieges
	if id == "repair":
		return "лавка цела"
	if id == "mushrooms":
		return "сегодня уже выбран" if treat and treat.chosen_today() else "будут утром"
	if id == "feed":
		return "сыта до утра"
	if id == "water":
		return "полит, жди заката"
	if (id == "charge" and not game.player.laser_unlocked) or (id == "lightning" and not game.player.has_lightning()):
		return "дар ещё спит"
	return "максимум"

# Строка под товарами: что есть сейчас и что станет после покупки
func _show_about(id: String) -> void:
	var level: int = game.upgrades.get(id, 0)
	var grows: bool = game.upgrades.has(id) and level < Balance.MAX_LEVEL
	var hero: Node = game.player
	var shop: Node = Signals.shop
	var now := ""
	var next := ""
	var step: Variant = Balance.step(id, level) if game.upgrades.has(id) else 0
	match id:
		"vitality":
			now = Lang.t("Здоровье героя: %d") % hero.max_health
			next = str(hero.max_health + step)
		"slide":
			now = Lang.t("Подкат отнимает у скелета %d%%") % roundi(hero.slide_power * 100.0)
			next = "%d%%" % roundi(minf(hero.slide_power + step, 1.0) * 100.0)
		"magnet":
			now = Lang.t("Магнит работает %d сек") % roundi(hero.magnet_time)
			next = Lang.t("%d сек") % roundi(hero.magnet_time + step)
		"sword":
			now = Lang.t("Урон палки: +%d") % hero.sword_bonus
			next = "+%d" % (hero.sword_bonus + step)
		"basket":
			now = Lang.t("Шаров в броске: %d, алмаз в лавке за %d 💰") % [1 + hero.extra_balls, _cost("diamond")["gold"]]
			next = Lang.t("%d, алмаз за %d 💰") % [1 + hero.extra_balls + step, Balance.cost("diamond", level + 1)["gold"]]
		"reach":
			now = Lang.t("Шары летят %d%% от обычного") % roundi(hero.ball_reach * 100.0)
			next = "%d%%" % roundi((hero.ball_reach + step) * 100.0)
		"lightning":
			now = Lang.t("Молния отнимает у врага %d%% здоровья") % roundi(hero.lightning_damage * 100.0)
			next = "%d%%" % roundi(minf(hero.lightning_damage + step, 1.0) * 100.0)
		"walls":
			now = Lang.t("Здоровье лавки: %d") % shop.max_value_health
			next = Lang.t("%d, и она похорошеет") % (shop.max_value_health + step)
		"repair":
			now = Lang.t("Сейчас у лавки %d из %d. Ремонт дорожает с каждым днём") % [shop.health, shop.max_value_health]
		"diamond":
			now = Lang.t("Бросок [Q] стоит %d 💎, сколько бы шаров ни вылетело") % Balance.THROW_DIAMONDS
		"charge":
			now = Lang.t("Запасных зарядов: %d из %d") % [hero.laser_spare, Balance.MAX_SPARE_CHARGES]
		"life":
			now = Lang.t("Жизней: %d из %d") % [hero.lives, hero.max_lives]
		"mushrooms":
			now = "Один из трёх на выбор, действует до следующего утра"
		"feed":
			now = "Сытая лавка всю ночь стоит на ножках и пинает скелетов"
		"water":
			now = "Скоро перед закатом зацветёт. Не успеешь добежать — полив пропал"
		"bones_gold":
			now = "Курс невыгодный: обмен — для тех, у кого всё уже куплено"
		"bones_red":
			now = "Красный алмаз — жизнь, заряд лазера или верхний уровень улучшения"
	_about.text = "%s  →  %s" % [now, next] if grows else now
	if _sieges_left(id) > 0:
		_about.text = Lang.t("%s.  Дальше — за отбитые осады") % Lang.t(now)

func _price_text(id: String) -> String:
	var cost := _cost(id)
	if cost.is_empty():
		return "выбрать"
	return "    ".join(cost.keys().map(func(money): return "%d %s" % [cost[money], ICONS[money]]))

func _refresh() -> void:
	_money_label.text = "     ".join(ICONS.keys().map(func(money): return "%s %d" % [ICONS[money], hud.balance(money)]))
	for item in GOODS:
		var id: String = item["id"]
		var button: WoodButton = _buttons[id]
		button.text = _title(item)
		if game.upgrades.has(id):
			button.text += "  (%d/%d)" % [game.upgrades[id], Balance.MAX_LEVEL]
		button.right_text = _price_text(id) if _is_available(id) else _unavailable_text(id)
		# Не disabled, а тусклая: иначе теряется фокус клавиатуры
		button.dim = not _can_buy(id)
	for key in _tabs:
		_tabs[key].dim = not GOODS.any(func(item): return item["tab"] == key and _can_buy(item["id"]))
	var chosen := _buttons.values().find_custom(func(button): return button.has_focus())
	if chosen >= 0:
		_show_about(_buttons.keys()[chosen])
