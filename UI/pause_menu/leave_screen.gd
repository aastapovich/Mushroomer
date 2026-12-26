class_name LeaveScreen
extends CanvasLayer
## «Выйти из игры?» — спрашиваем, чтобы случайное нажатие не стоило всего, что сделано с утра.
## Открывается из паузы. Выбрана всегда доска «Остаться», Esc — тоже остаться.

var _menu: Node           # меню под вопросом: прячем, чтобы стрелки не уходили на его кнопки
var _button: Control      # куда вернуть фокус
var _title: String
var _leave: Callable
var _save: Callable       # сохраняет и отвечает, вышло ли

static func open(parent: Node, menu: Node, button: Control, title: String, leave: Callable, save: Callable) -> void:
	var screen := LeaveScreen.new()
	screen._menu = menu
	screen._button = button
	screen._title = title
	screen._leave = leave
	screen._save = save
	menu.hide()
	parent.add_child(screen)

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var box := Wood.screen(self, _title, 18)
	var note := Wood.text(box, "Всё, что было после последнего сохранения, пропадёт", 24)
	if not _save.is_valid():
		note.text = Tuning.NOT_SAVED if Tuning.testing else "Здесь сохраниться нельзя: этот путь придётся пройти заново"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # уже столбов
	note.custom_minimum_size.x = 400.0
	note.add_theme_constant_override("outline_size", 8)
	note.add_theme_color_override("font_outline_color", Wood.DARK)
	var stay := Wood.button(box, "Остаться", 32, Vector2(330, 58))
	stay.pressed.connect(close)
	if _save.is_valid():
		Wood.button(box, "Сохранить и выйти", 32, Vector2(330, 58)).pressed.connect(func():
			if _save.call():
				_leave.call()
			else:
				note.text = "Сохранить не вышло")
	Wood.button(box, "Выйти без сохранения", 32, Vector2(330, 58)).pressed.connect(_leave)
	stay.grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	_menu.show()
	_button.grab_focus()
	queue_free()
