class_name DefeatScreen
extends CanvasLayer
## Экран поражения: лавка разрушена. Игра при этом стоит на паузе.

var has_save: bool = false
var days: int = 1
var killed: int = 0
var king_fallen: bool = false  # лавку разрушило войско уже павшего Короля

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := Wood.screen(root, "Лавка разрушена", 20, Color(0.08, 0.0, 0.0, 0.82))
	var title: WoodLabel = box.get_node("Title")
	title.letter_size = 60
	title.tint = Color(1.0, 0.36, 0.15)
	title.tilt = -3.5  # вывеску перекосило
	var paper := WoodPaper.new()
	paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(paper)
	var lines := VBoxContainer.new()
	paper.add_child(lines)
	Wood.text(lines, "Король пал, но его войско унесло Лунный Шар..." if king_fallen else "Лунный Шар снова у скелетов...", 26, Wood.INK)
	Wood.text(lines, Lang.t("День: %d     Врагов повержено: %d") % [days, killed], 24, Wood.RED_INK)

	var first: Button
	if has_save:
		first = Wood.button(box, "Загрузить сохранение")
		first.pressed.connect(LoadScreen.open.bind(self, root, first))
	var restart := Wood.button(box, "Начать заново")
	restart.pressed.connect(func():
		_leave(func(): get_tree().reload_current_scene()))
	Wood.button(box, "В меню").pressed.connect(func():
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
