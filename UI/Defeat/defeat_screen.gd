class_name DefeatScreen
extends CanvasLayer
## Экран поражения: лавка разрушена. Игра при этом стоит на паузе.

var has_save: bool = false
var days: int = 1
var killed: int = 0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.0, 0.0, 0.85)
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	_add_label(box, "Лавка разрушена", 64, Color(1.0, 0.35, 0.25))
	_add_label(box, "Лунный Шар снова у скелетов...", 24, Color(0.8, 0.8, 0.85))
	_add_label(box, "День: %d     Врагов повержено: %d" % [days, killed], 24, Color(1.0, 0.85, 0.4))

	var first: Button
	if has_save:
		first = _add_button(box, "Загрузить сохранение", func():
			Global.load_on_start = true
			_leave(func(): get_tree().reload_current_scene()))
	var restart := _add_button(box, "Начать заново", func():
		_leave(func(): get_tree().reload_current_scene()))
	_add_button(box, "В меню", func():
		_leave(func(): get_tree().change_scene_to_file("res://UI/MainMenu/main.tscn")))
	if not first:
		first = restart

	# Короткая задержка: герой бьёт пробелом, а пробел нажимает кнопку в фокусе
	root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.8)
	tween.tween_callback(first.grab_focus)

func _leave(action: Callable) -> void:
	get_tree().paused = false
	action.call()

func _add_label(parent: Node, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)

func _add_button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 48)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button
