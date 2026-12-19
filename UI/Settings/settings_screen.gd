class_name SettingsScreen
extends CanvasLayer
## Настройки: открываются из главного меню и из паузы. Закрыть — кнопка или Esc.
## Новая вкладка: добавить _add_tab("Название") в _ready и наполнить её.

# Вкладка «Звук»: ползунок в Sounds, надпись, какой звук сыграть для пробы
const VOLUMES := [
	["Общий", "Общий уровень", "Монета"],
	["Музыка", "Музыка в игре", ""],            # музыка и так играет
	["Звуки", "Звуки в игре", "Меч_попадание"],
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
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.08, 0.8)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)
	var title := _add_label(box, "Настройки", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_tabs = TabContainer.new()
	_tabs.add_theme_font_size_override("font_size", 24)
	box.add_child(_tabs)

	var sound := _add_tab("Звук")
	for row in VOLUMES:
		_add_volume(sound, row[0], row[1], row[2])

	var back := Button.new()
	back.text = "Назад  [Esc]"
	back.custom_minimum_size = Vector2(250, 50)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.add_theme_font_size_override("font_size", 24)
	back.pressed.connect(close)
	box.add_child(back)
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

# Строка: надпись, ползунок 0..10, число. Мышью или стрелками влево-вправо
func _add_volume(column: VBoxContainer, bus: String, text: String, sample: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	var label := _add_label(row, text, 24)
	label.custom_minimum_size.x = 250.0
	var slider := HSlider.new()
	slider.max_value = Sounds.MAX_LEVEL
	slider.step = 1.0
	slider.tick_count = Sounds.MAX_LEVEL + 1
	slider.ticks_on_borders = true
	slider.value = Sounds.get_level(bus)
	slider.custom_minimum_size = Vector2(330, 36)
	row.add_child(slider)
	var number := _add_label(row, str(Sounds.get_level(bus)), 24)
	number.custom_minimum_size.x = 36.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Выбранная строка подсвечена: видно, что двигают стрелки
	slider.focus_entered.connect(label.add_theme_color_override.bind("font_color", Color(1.0, 0.85, 0.4)))
	slider.focus_exited.connect(label.remove_theme_color_override.bind("font_color"))
	slider.value_changed.connect(func(level: float):
		number.text = str(int(level))
		Sounds.set_level(bus, int(level))
		if sample != "":
			Sounds.sample(sample))

func _add_label(parent: Node, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label