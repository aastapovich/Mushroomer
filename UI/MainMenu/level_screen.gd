class_name LevelScreen
extends CanvasLayer
## Выбор сложности перед новой игрой. Названия — в Globals/levels.gd, числа — в Globals/balance.gd.

signal chosen

var _menu: Node
var _button: Control

static func open(parent: Node, menu: Node, button: Control) -> LevelScreen:
	var screen := LevelScreen.new()
	screen._menu = menu
	screen._button = button
	menu.hide()
	parent.add_child(screen)
	return screen

func _ready() -> void:
	layer = 11
	var box := Wood.screen(self, "Сложность", 22)
	for i in Levels.LIST.size():
		var level: Dictionary = Levels.LIST[i]
		var button := Wood.button(box, level["name"], 42, Vector2(290, 60))
		button.pressed.connect(func():
			Global.level = i
			chosen.emit())
		if level["text"] != "":
			Wood.text(box, level["text"], 22)
		if i == Global.level:
			button.grab_focus()
	Wood.button(box, "Назад  [Esc]", 26, Vector2(230, 46)).pressed.connect(close)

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
