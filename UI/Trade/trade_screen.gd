class_name TradeScreen
extends CanvasLayer
## Торговля в лавке. Открывается на F рядом с лавкой, игра при этом на паузе.
## Товары разложены по вкладкам; новый товар — строчка в GOODS с нужной вкладкой.

signal closed

const SWORD_STEP := 5        ## Урон палки за уровень
const VITALITY_STEP := 20    ## Здоровье героя за уровень
const WALLS_STEP := 250      ## Здоровье лавки за уровень
const REPAIR_AMOUNT := 200
const MAGNET_STEP := 2.0     ## Секунд магнита за уровень (20 → 30)
const SLIDE_STEP := 0.1      ## Доля здоровья скелета, которую подкат отнимает дополнительно (50% → 100%)
const BASKET_BALLS := 1      ## Шаров к броску за уровень корзины (1 → 6)
const BASKET_REACH := 0.12   ## На сколько дальше летят за уровень (до +60%)
const MAX_LEVEL := 5
const SIEGES_FOR_LEVEL := [0, 2, 4, 6, 8]  ## Сколько осад надо отбить, чтобы открылся 1-й, 2-й… уровень улучшений
const PRICE_GROWTH := [1, 2, 5, 10, 20]  ## Во сколько раз дороже первого каждый уровень улучшения
const MAX_SPARE_CHARGES := 3
const ICONS := {"gold": "💰", "bones": "🦴", "tokens": "🎫"}

const SWORD_GROWTH := [1, 6, 15, 30, 60]  ## То же для палки: она дорожает круче всех
const SWORD_DIAMONDS := [2, 3, 5, 8, 12]  ## Алмазы к цене палки. Видны сразу, но платить их надо
const DIAMONDS_STAGE := 1                 ## с этой главы: 1 — найден Дом монстров, 2 — проснулся Король

# Вкладка тускнеет, когда в ней нечего купить
const TABS := [["hero", "❤ Умения"], ["weapon", "⚔ Оружие"], ["shop", "🏠 Лавка"]]

# tab — вкладка; cost — цена; у улучшений умножается на growth, а если его нет — на PRICE_GROWTH
const GOODS := [
	{"id": "vitality", "tab": "hero",   "cost": 50, "money": "bones", "text": "❤ Костяной отвар: +20 к здоровью"},
	{"id": "slide",    "tab": "hero",   "cost": 40, "money": "bones", "text": "👢 Сильный подкат: +10% урона"},
	{"id": "magnet",   "tab": "hero",   "cost": 40, "money": "gold",  "text": "🧲 Сильный магнит: +2 сек автосбора"},
	{"id": "life",     "tab": "hero",   "cost": 2,  "money": "tokens", "text": "💖 Жизнь герою: +1"},
	{"id": "sword",    "tab": "weapon", "cost": 30, "money": "gold",  "text": "⚔ Крепкая палка: +5 к урону", "growth": SWORD_GROWTH, "diamonds": SWORD_DIAMONDS},
	{"id": "basket",   "tab": "weapon", "cost": 40, "money": "gold",  "text": "🧺 Большая корзина: +1 шар"},
	{"id": "diamond",  "tab": "weapon", "cost": 10, "money": "gold",  "text": "💎 Алмаз для магического шара"},
	{"id": "charge",   "tab": "weapon", "cost": 1,  "money": "tokens", "text": "⚡ Запасной заряд лазера"},
	{"id": "walls",    "tab": "shop",   "cost": 60, "money": "bones", "text": "🏠 Перестроить лавку: +250"},
	{"id": "repair",   "tab": "shop",   "cost": 20, "money": "gold",  "text": "🔨 Ремонт лавки: +200"},
]
const ROW := Vector2(720, 56)
const GAP := 9

static var _last_tab: String = "hero"   # открывается там, где закрыли

var game: Node
var hud: GameHUD
var tab: String
var _money_label: WoodLabel
var _about: Label     # что даст выбранный товар
var _filler := Control.new()   # во вкладках разное число досок, а вывеска не должна прыгать
var _buttons := {}    # id -> WoodButton
var _tabs := {}       # вкладка -> WoodButton

func _ready() -> void:
	layer = 9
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
		var button := Wood.button(box, item["text"], 25, ROW)
		button.carved = false
		button.sway = false
		button.pressed.connect(buy.bind(item["id"]))
		button.focus_entered.connect(_show_about.bind(item["id"]))
		button.mouse_entered.connect(button.grab_focus)
		button.set_meta(Sounds.OWN_SOUND, true)  # «Покупка» или «Отказ»
		_buttons[item["id"]] = button
	box.add_child(_filler)
	_about = Wood.text(box, " ", 23)
	Wood.button(box, "Закрыть  [F]", 26, Vector2(230, 46)).pressed.connect(close)
	_refresh()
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

func show_tab(id: String) -> void:
	tab = id
	_last_tab = id
	for key in _tabs:
		_tabs[key].chosen = key == id
	var first := ""
	var rows := {}
	for item in GOODS:
		rows[item["tab"]] = rows.get(item["tab"], 0) + 1
		_buttons[item["id"]].visible = item["tab"] == id
		if first == "" and item["tab"] == id:
			first = item["id"]
	var missing: int = rows.values().max() - rows[id]
	_filler.visible = missing > 0
	_filler.custom_minimum_size.y = missing * (ROW.y + GAP) - GAP
	_buttons[first].grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("trade") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("left") or event.is_action_pressed("ui_left"):
		_turn_page(-1)
	elif event.is_action_pressed("right") or event.is_action_pressed("ui_right"):
		_turn_page(1)

func _turn_page(step: int) -> void:
	get_viewport().set_input_as_handled()
	var ids := _tabs.keys()
	show_tab(ids[posmod(ids.find(tab) + step, ids.size())])

func close() -> void:
	closed.emit()
	queue_free()

func buy(id: String) -> void:
	var item := _find(id)
	if not _is_available(id) or not _pay(item):
		Sounds.ui("Отказ")
		return
	Sounds.ui("Новая_жизнь" if id == "life" and Sounds.has("Новая_жизнь") else "Покупка")
	match id:
		"repair":
			Signals.shop.repair(REPAIR_AMOUNT)
		"diamond":
			Signals.diamond_changed.emit(1)
		"charge":
			game.player.laser_spare += 1
			game.player.notify_laser()
		"life":
			game.player.add_life()
		_:
			var levels: Dictionary = game.upgrades.duplicate()
			levels[id] += 1
			game.set_upgrades(levels)
			# Новый запас сразу заполнен
			if id == "vitality":
				game.player.health += VITALITY_STEP
				Signals.player_health_changed.emit(game.player.health)
			elif id == "walls":
				Signals.shop.repair(WALLS_STEP)
				Signals.shop.visual.celebrate()
				hud.hint("Лавка стала крепче и наряднее 🏠")
	_refresh()

func _pay(item: Dictionary) -> bool:
	if not _can_pay(item):
		return false
	hud.try_spend_diamond(_diamonds_due(item))
	var price := _price(item)
	match item["money"]:
		"gold":   return hud.try_spend_gold(price)
		"bones":  return hud.try_spend_bones(price)
		"tokens": return hud.try_spend_tokens(price)
	return false

func _can_pay(item: Dictionary) -> bool:
	return _balance(item["money"]) >= _price(item) and hud.diamond_count >= _diamonds_due(item)

# Сколько алмазов стоит следующий уровень (0 — у товара нет цены в алмазах)
func _diamonds(item: Dictionary) -> int:
	return item["diamonds"][mini(game.upgrades[item["id"]], MAX_LEVEL - 1)] if item.has("diamonds") else 0

# Сколько алмазов нужно отдать сейчас: в начале истории — нисколько
func _diamonds_due(item: Dictionary) -> int:
	return _diamonds(item) if game.story_stage >= DIAMONDS_STAGE else 0

func _balance(money: String) -> int:
	match money:
		"gold":   return hud.gold_count
		"bones":  return hud.bones_bank_count
		"tokens": return hud.tokens_count
	return 0

func _find(id: String) -> Dictionary:
	for item in GOODS:
		if item["id"] == id:
			return item
	return {}

func _price(item: Dictionary) -> int:
	if game.upgrades.has(item["id"]):
		return item["cost"] * item.get("growth", PRICE_GROWTH)[mini(game.upgrades[item["id"]], MAX_LEVEL - 1)]
	return item["cost"]

## До какого уровня можно улучшать, отбив столько осад
static func open_level(sieges: int) -> int:
	return SIEGES_FOR_LEVEL.filter(func(need): return need <= sieges).size()

# Сколько осад ещё отбить до следующего уровня; 0 — он уже открыт
func _sieges_left(id: String) -> int:
	if not game.upgrades.has(id) or game.upgrades[id] >= MAX_LEVEL:
		return 0
	return maxi(SIEGES_FOR_LEVEL[game.upgrades[id]] - game.sieges_won, 0)

# Есть ли что покупать (деньги не учитываются)
func _is_available(id: String) -> bool:
	if game.upgrades.has(id):
		return game.upgrades[id] < MAX_LEVEL and _sieges_left(id) == 0
	match id:
		"repair":
			return Signals.shop.health < Signals.shop.max_value_health
		"charge":
			return game.player.laser_unlocked and game.player.laser_spare < MAX_SPARE_CHARGES
		"life":
			return game.player.lives < game.player.max_lives
	return true

func _unavailable_text(id: String) -> String:
	var sieges := _sieges_left(id)
	if sieges > 0:
		return "ещё %d %s" % [sieges, "осада" if sieges == 1 else ("осады" if sieges < 5 else "осад")]
	if id == "repair":
		return "лавка цела"
	if id == "charge" and not game.player.laser_unlocked:
		return "дар ещё спит"
	return "максимум"

# Строка под товарами: что есть сейчас и что станет после покупки
func _show_about(id: String) -> void:
	var level: int = game.upgrades.get(id, 0)
	var grows: bool = game.upgrades.has(id) and level < MAX_LEVEL
	var hero: Node = game.player
	var shop: Node = Signals.shop
	var now := ""
	var next := ""
	match id:
		"vitality":
			now = "Здоровье героя: %d" % hero.max_health
			next = str(hero.max_health + VITALITY_STEP)
		"slide":
			now = "Подкат отнимает у скелета %d%%" % roundi(hero.slide_power * 100.0)
			next = "%d%%" % roundi((hero.slide_power + SLIDE_STEP) * 100.0)
		"magnet":
			now = "Магнит работает %d сек" % roundi(hero.magnet_time)
			next = "%d сек" % roundi(hero.magnet_time + MAGNET_STEP)
		"sword":
			now = "Урон палки: +%d" % hero.sword_bonus
			next = "+%d" % (hero.sword_bonus + SWORD_STEP)
		"basket":
			now = "В броске %s" % _throw_text(level)
			next = _throw_text(level + 1)
		"walls":
			now = "Здоровье лавки: %d" % shop.max_value_health
			next = "%d, и она похорошеет" % (shop.max_value_health + WALLS_STEP)
		"repair":
			now = "Сейчас у лавки %d из %d" % [shop.health, shop.max_value_health]
		"diamond":
			now = "Один бросок из корзины [Q] стоит %d 💎" % hero.diamond_cost
		"charge":
			now = "Запасных зарядов: %d из %d" % [hero.laser_spare, MAX_SPARE_CHARGES]
		"life":
			now = "Жизней: %d из %d" % [hero.lives, hero.max_lives]
	_about.text = "%s  →  %s" % [now, next] if grows else now
	if _sieges_left(id) > 0:
		_about.text = "%s.  Дальше — за отбитые осады" % now

func _throw_text(level: int) -> String:
	var balls := 1 + level * BASKET_BALLS
	var word := "шар" if balls == 1 else ("шара" if balls < 5 else "шаров")
	return "%d %s" % [balls, word] + (", дальность +%d%%" % roundi(level * BASKET_REACH * 100.0) if level > 0 else "")

func _refresh() -> void:
	_money_label.text = "💰 %d     🦴 %d     🎫 %d     💎 %d" % [
		hud.gold_count, hud.bones_bank_count, hud.tokens_count, hud.diamond_count]
	for item in GOODS:
		var id: String = item["id"]
		var button: WoodButton = _buttons[id]
		button.text = item["text"]
		if game.upgrades.has(id):
			button.text += "  (%d/%d)" % [game.upgrades[id], MAX_LEVEL]
		var price := "%d %s" % [_price(item), ICONS[item["money"]]]
		button.right_note = ""
		if not _is_available(id):
			price = _unavailable_text(id)
		elif item.has("diamonds"):
			var diamonds := "%d 💎" % _diamonds(item)
			# Пока алмазы платить не надо, их цена приглушена
			if _diamonds_due(item) == 0:
				button.right_note = diamonds + "    "
			else:
				price = diamonds + "    " + price
		button.right_text = price
		# Не disabled, а тусклая: иначе теряется фокус клавиатуры
		button.dim = not (_is_available(id) and _can_pay(item))
	for key in _tabs:
		_tabs[key].dim = not GOODS.any(func(item): return item["tab"] == key and _is_available(item["id"]) and _can_pay(item))
	var chosen := _buttons.values().find_custom(func(button): return button.has_focus())
	if chosen >= 0:
		_show_about(_buttons.keys()[chosen])
