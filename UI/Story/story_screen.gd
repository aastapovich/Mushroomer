class_name StoryScreen
extends CanvasLayer
## Страницы истории и задания (тексты — в story.gd). Игра при этом на паузе.
## Дальше — пробел или Enter, пропустить всё — Esc.

signal closed

var pages: Array = []
var _page: int = 0
var _body: VBoxContainer
var _button: Button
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
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.07, 0.88)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 28)
	center.add_child(box)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 18)
	box.add_child(_body)
	_button = Button.new()
	_button.custom_minimum_size = Vector2(320, 50)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.add_theme_font_size_override("font_size", 22)
	_button.pressed.connect(next)
	box.add_child(_button)
	_show_page()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func next() -> void:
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
	_add_label(page["title"], 46, Color(1.0, 0.85, 0.4))
	if page["text"] != "":
		_add_label(page["text"], 23, Color(0.88, 0.92, 0.95))
	if page.has("keys"):
		_add_keys(page["keys"])
	if page.get("link", "") != "":
		_add_link(page["link"])
	_button.text = "Дальше" if _page < pages.size() - 1 else page.get("button", "В бой!")
	# Короткая задержка: герой бьёт пробелом, а пробел нажимает кнопку в фокусе
	_button.release_focus()
	_body.modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_body, "modulate:a", 1.0, 0.6)
	_tween.tween_callback(_button.grab_focus)

func _add_label(text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_body.add_child(label)

func _add_link(url: String) -> void:
	var link := LinkButton.new()
	link.text = url.trim_prefix("https://")
	link.uri = url
	link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	link.add_theme_font_size_override("font_size", 23)
	link.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	_body.add_child(link)

func _add_keys(keys: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	for pair in keys:
		for i in 2:
			var label := Label.new()
			label.text = pair[i]
			label.add_theme_font_size_override("font_size", 21)
			label.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0) if i == 0 else Color(0.85, 0.88, 0.9))
			if i == 0:
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(label)
