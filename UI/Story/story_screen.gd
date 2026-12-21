class_name StoryScreen
extends CanvasLayer
## Страницы истории и задания (тексты — в story.gd). Игра при этом на паузе.
## Дальше — пробел или Enter, пропустить всё — Esc.

signal closed

var choice: int = -1           # какую кнопку выбрали на странице с "buttons"; -1 — закрыли иначе

var pages: Array = []
var _page: int = 0
var _title: WoodLabel
var _body: VBoxContainer
var _button: Button
var _choices: Array[Button] = []
var _tween: Tween

## Страницы поверх меню (управление, об игре). Закрылись — меню и фокус возвращаются
static func open(parent: Node, menu: Node, button: Control, menu_pages: Array) -> void:
	var screen := StoryScreen.new()
	screen.pages = menu_pages
	menu.hide()
	screen.closed.connect(func():
		menu.show()
		button.grab_focus())
	parent.add_child(screen)

func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var box := Wood.screen(self, "", 22, Color(0.02, 0.04, 0.07, 0.8))
	_title = box.get_node("Title")
	_title.max_width = 760.0
	var paper := WoodPaper.new()
	paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(paper)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	paper.add_child(_body)
	_button = Wood.button(box, "Дальше", 30, Vector2(240, 50))
	_button.pressed.connect(next)
	_show_page()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func next() -> void:
	if _choices and _page == pages.size() - 1:
		choice = _choices.size() - 1
	_page += 1
	if _page >= pages.size():
		close()
	else:
		_show_page()

func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()

func _show_page() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var page: Dictionary = pages[_page]
	_title.text = page["title"]
	# Текст вместе с клавишами еле помещается по высоте: такая страница плотнее
	var tight: bool = page["text"] != "" and page.has("keys")
	_body.add_theme_constant_override("separation", 8 if tight else 14)
	_button.get_parent().add_theme_constant_override("separation", 12 if tight else 22)
	if page["text"] != "":
		Wood.text(_body, page["text"], 21 if tight else 24, Wood.INK)
	if page.has("keys"):
		_add_keys(page["keys"], tight)
	if page.get("link", "") != "":
		_add_link(page["link"])
	_button.text = "Дальше" if _page < pages.size() - 1 else page.get("button", "В бой!")
	_add_choices(page.get("buttons", []))
	# Короткая задержка: герой бьёт пробелом, а пробел нажимает кнопку в фокусе
	_button.release_focus()
	_body.modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_body, "modulate:a", 1.0, 0.6)
	_tween.tween_callback((_choices[0] if _choices else _button).grab_focus)

# Последняя страница с выбором: вместо «Дальше» — свои кнопки. «Дальше» и Esc выбирают последнюю
func _add_choices(words: Array) -> void:
	for old in _choices:
		old.queue_free()
	_choices.clear()
	_button.visible = words.is_empty()
	for i in words.size():
		var button := Wood.button(_button.get_parent(), words[i], 30, Vector2(300, 50))
		button.pressed.connect(func():
			choice = i
			close())
		_choices.append(button)

func _add_link(url: String) -> void:
	var link := LinkButton.new()
	link.text = url.trim_prefix("https://")
	link.uri = url
	link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	link.add_theme_font_size_override("font_size", 23)
	link.add_theme_color_override("font_color", Wood.RED_INK)
	_body.add_child(link)

func _add_keys(keys: Array, tight: bool) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 0 if tight else 6)
	_body.add_child(grid)
	for pair in keys:
		for i in 2:
			var label := Wood.text(grid, pair[i], 20 if tight else 22, Wood.RED_INK if i == 0 else Wood.INK)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT
