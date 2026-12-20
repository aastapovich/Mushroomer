class_name SettingsScreen
extends CanvasLayer
## Настройки: открываются из главного меню и из паузы. Закрыть — кнопка или Esc.
## Новая вкладка: добавить _add_tab("Название") в _ready и наполнить её.

# Вкладка «Звук»: ползунок в Sounds, надпись, какой звук сыграть для пробы
const VOLUMES := [
	["Общий", "Общий уровень", "Монета"],
	["Музыка", "Музыка в игре", ""],            # музыка и так играет
	["Звуки", "Звуки в игре", "Палка_попадание"],
	["Эффекты", "Звуковые эффекты", "Монета"],
	["Окружение", "Окружение", "Ночной_лес"],
]

var _menu: Node           # меню под настройками: прячем, чтобы стрелки не уходили на его кнопки
var _button: Control      # куда вернуть фокус
var _tabs: TabContainer

static func open(parent: Node, menu: Node, button: Control) -> void:
	var screen := SettingsScreen.new()
	screen._menu = menu
	screen._button = button
	menu.hide()
	parent.add_child(screen)

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var box := Wood.screen(self, "Настройки", 22)
	var paper := WoodPaper.new()
	box.add_child(paper)
	_tabs = TabContainer.new()
	_tabs.add_theme_font_size_override("font_size", 24)
	paper.add_child(_tabs)

	var sound := _add_tab("Звук")
	for row in VOLUMES:
		_add_volume(sound, row[0], row[1], row[2])

	var battle := _add_tab("Бой")
	_add_slider(battle, "Тряска и вспышки", Juice.get_level(), Juice.MAX_LEVEL, func(level: int):
		Juice.set_level(level))

	Wood.button(box, "Назад  [Esc]", 26, Vector2(230, 46)).pressed.connect(close)
	sound.find_children("*", "HSlider", true, false)[0].grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	if is_queued_for_deletion():
		return
	_menu.show()
	_button.grab_focus()
	queue_free()

func _add_tab(text: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = text
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_tabs.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	margin.add_child(column)
	return column

func _add_volume(column: VBoxContainer, bus: String, text: String, sample: String) -> void:
	_add_slider(column, text, Sounds.get_level(bus), Sounds.MAX_LEVEL, func(level: int):
		Sounds.set_level(bus, level)
		if sample != "":
			Sounds.sample(sample))

# Строка: надпись, ползунок 0..10, число. Мышью или стрелками влево-вправо
func _add_slider(column: VBoxContainer, text: String, now: int, top: int, changed: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	var label := _add_label(row, text, 24)
	label.custom_minimum_size.x = 250.0
	var slider := HSlider.new()
	slider.max_value = top
	slider.step = 1.0
	slider.tick_count = top + 1
	slider.ticks_on_borders = true
	slider.value = now
	slider.custom_minimum_size = Vector2(330, 36)
	row.add_child(slider)
	var number := _add_label(row, str(now), 24)
	number.custom_minimum_size.x = 36.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Выбранная строка подсвечена: видно, что двигают стрелки
	slider.focus_entered.connect(label.add_theme_color_override.bind("font_color", Wood.RED_INK))
	slider.focus_exited.connect(label.add_theme_color_override.bind("font_color", Wood.INK))
	slider.value_changed.connect(func(level: float):
		number.text = str(int(level))
		changed.call(int(level)))

func _add_label(parent: Node, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Wood.INK)
	parent.add_child(label)
	return label
