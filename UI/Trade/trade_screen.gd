class_name TradeScreen
extends CanvasLayer
## Торговля в лавке. Открывается на F рядом с лавкой, игра при этом на паузе.

signal closed

const SWORD_STEP := 5        ## Урон меча за уровень
const VITALITY_STEP := 20    ## Здоровье героя за уровень
const WALLS_STEP := 250      ## Здоровье лавки за уровень
const REPAIR_AMOUNT := 200
const MAGNET_STEP := 2.0     ## Секунд магнита за уровень (20 → 30)
const MAX_LEVEL := 5
const PRICE_GROWTH := [1, 2, 5, 10, 20]  ## Во сколько раз дороже первого каждый уровень улучшения
const MAX_SPARE_CHARGES := 3
const ICONS := {"gold": "💰", "bones": "🦴", "tokens": "🎫"}

# cost — цена; у улучшений умножается на PRICE_GROWTH
const GOODS := [
	{"id": "sword",    "cost": 30, "money": "gold",  "text": "⚔ Острый меч: +5 к урону"},
	{"id": "vitality", "cost": 50, "money": "bones", "text": "❤ Костяной отвар: +20 к здоровью"},
	{"id": "walls",    "cost": 60, "money": "bones", "text": "🏠 Крепкие стены: +250 к здоровью лавки"},
	{"id": "magnet",   "cost": 40, "money": "gold",  "text": "🧲 Сильный магнит: +2 сек автосбора"},
	{"id": "repair",   "cost": 20, "money": "gold",  "text": "🔨 Ремонт лавки: +200"},
	{"id": "diamond",  "cost": 10, "money": "gold",  "text": "💎 Алмаз для магического шара"},
	{"id": "charge",   "cost": 1,  "money": "tokens", "text": "⚡ Запасной заряд лазера"},
	{"id": "life",     "cost": 2,  "money": "tokens", "text": "💖 Жизнь герою: +1"},
]

var game: Node
var hud: GameHUD
var _money_label: Label
var _buttons := {}  # id -> Button

func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.08, 0.8)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)

	_add_label(box, "Лавка", 48, Color(1.0, 0.85, 0.4))
	_money_label = _add_label(box, "", 24, Color.WHITE)
	for item in GOODS:
		var button := _add_button(box, buy.bind(item["id"]))
		button.set_meta(Sounds.OWN_SOUND, true)  # «Покупка» или «Отказ»
		_buttons[item["id"]] = button
	_add_button(box, close).text = "Закрыть  [F]"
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
	if not _is_available(id) or not _pay(item["money"], _price(item)):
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
	_refresh()

func _pay(money: String, price: int) -> bool:
	match money:
		"gold":   return hud.try_spend_gold(price)
		"bones":  return hud.try_spend_bones(price)
		"tokens": return hud.try_spend_tokens(price)
	return false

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
		return item["cost"] * PRICE_GROWTH[mini(game.upgrades[item["id"]], MAX_LEVEL - 1)]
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
		var button: Button = _buttons[id]
		var price := _price(item)
		var text: String = item["text"]
		if game.upgrades.has(id):
			text += "  (%d/%d)" % [game.upgrades[id], MAX_LEVEL]
		if _is_available(id):
			text += "  —  %d %s" % [price, ICONS[item["money"]]]
		else:
			text += "  —  " + _unavailable_text(id)
		button.text = text
		# Не disabled, а тусклая: иначе теряется фокус клавиатуры
		var enough: bool = _balance(item["money"]) >= price
		button.modulate.a = 1.0 if _is_available(id) and enough else 0.45

func _add_label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _add_button(parent: Node, action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(620, 46)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
