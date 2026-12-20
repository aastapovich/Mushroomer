class_name TradeScreen
extends CanvasLayer
## Торговля в лавке. Открывается на F рядом с лавкой, игра при этом на паузе.

signal closed

const SWORD_STEP := 5        ## Урон палки за уровень
const VITALITY_STEP := 20    ## Здоровье героя за уровень
const WALLS_STEP := 250      ## Здоровье лавки за уровень
const REPAIR_AMOUNT := 200
const MAGNET_STEP := 2.0     ## Секунд магнита за уровень (20 → 30)
const SLIDE_STEP := 0.1      ## Доля здоровья скелета, которую подкат отнимает дополнительно (50% → 100%)
const MAX_LEVEL := 5
const PRICE_GROWTH := [1, 2, 5, 10, 20]  ## Во сколько раз дороже первого каждый уровень улучшения
const MAX_SPARE_CHARGES := 3
const ICONS := {"gold": "💰", "bones": "🦴", "tokens": "🎫"}

const SWORD_GROWTH := [1, 6, 15, 30, 60]  ## То же для палки: она дорожает круче всех
const SWORD_DIAMONDS := [2, 3, 5, 8, 12]  ## Алмазы к цене палки. Видны сразу, но платить их надо
const DIAMONDS_STAGE := 1                 ## с этой главы: 1 — найден Дом монстров, 2 — проснулся Король

# cost — цена; у улучшений умножается на growth, а если его нет — на PRICE_GROWTH
const GOODS := [
	{"id": "sword",    "cost": 30, "money": "gold",  "text": "⚔ Крепкая палка: +5 к урону", "growth": SWORD_GROWTH, "diamonds": SWORD_DIAMONDS},
	{"id": "vitality", "cost": 50, "money": "bones", "text": "❤ Костяной отвар: +20 к здоровью"},
	{"id": "walls",    "cost": 60, "money": "bones", "text": "🏠 Перестроить лавку: +250 к её здоровью"},
	{"id": "magnet",   "cost": 40, "money": "gold",  "text": "🧲 Сильный магнит: +2 сек автосбора"},
	{"id": "slide",    "cost": 40, "money": "bones", "text": "👢 Сильный подкат: +10% урона скелетам"},
	{"id": "repair",   "cost": 20, "money": "gold",  "text": "🔨 Ремонт лавки: +200"},
	{"id": "diamond",  "cost": 10, "money": "gold",  "text": "💎 Алмаз для магического шара"},
	{"id": "charge",   "cost": 1,  "money": "tokens", "text": "⚡ Запасной заряд лазера"},
	{"id": "life",     "cost": 2,  "money": "tokens", "text": "💖 Жизнь герою: +1"},
]

var game: Node
var hud: GameHUD
var _money_label: WoodLabel
var _buttons := {}  # id -> WoodButton

func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var box := Wood.screen(self, "Лавка", 6)
	_money_label = WoodLabel.new()
	_money_label.carved = false
	_money_label.letter_size = 26
	_money_label.on_board = true
	_money_label.tint = Wood.CREAM
	box.add_child(_money_label)
	for item in GOODS:
		var button := Wood.button(box, item["text"], 23, Vector2(700, 46))
		button.carved = false
		button.sway = false
		button.pressed.connect(buy.bind(item["id"]))
		button.set_meta(Sounds.OWN_SOUND, true)  # «Покупка» или «Отказ»
		_buttons[item["id"]] = button
	Wood.button(box, "Закрыть  [F]", 26, Vector2(230, 46)).pressed.connect(close)
	_refresh()
	_buttons["sword"].grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("trade") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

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

# Есть ли что покупать (деньги не учитываются)
func _is_available(id: String) -> bool:
	if game.upgrades.has(id):
		return game.upgrades[id] < MAX_LEVEL
	match id:
		"repair":
			return Signals.shop.health < Signals.shop.max_value_health
		"charge":
			return game.player.laser_unlocked and game.player.laser_spare < MAX_SPARE_CHARGES
		"life":
			return game.player.lives < game.player.max_lives
	return true

func _unavailable_text(id: String) -> String:
	if id == "repair":
		return "лавка цела"
	if id == "charge" and not game.player.laser_unlocked:
		return "дар ещё спит"
	return "максимум"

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
