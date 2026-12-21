class_name LoadScreen
extends CanvasLayer
## Список сохранений: открывается из главного меню, с паузы и после поражения.

const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var _menu: Node           # меню под списком: прячем, чтобы стрелки не уходили на его кнопки
var _button: Control      # куда вернуть фокус

static func open(parent: Node, menu: Node, button: Control) -> void:
	var screen := LoadScreen.new()
	screen._menu = menu
	screen._button = button
	menu.hide()
	parent.add_child(screen)

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	var box := Wood.screen(self, "Загрузить", 16)
	var saves := Saves.list()
	var first: Button
	for save in saves:
		var row := Wood.button(box, _describe(save), 25, Vector2(790, 52))
		row.carved = false
		row.sway = false
		row.right_text = _when(save)
		row.pressed.connect(func(): Saves.start(get_tree(), save["path"]))
		if not first:
			first = row
	if saves.is_empty():
		var paper := WoodPaper.new()
		box.add_child(paper)
		Wood.text(paper, "Сохранений пока нет: игра сохраняется сама каждое утро", 24, Wood.INK)
	var back := Wood.button(box, "Назад  [Esc]", 26, Vector2(230, 46))
	back.pressed.connect(close)
	if not first:
		first = back
	first.grab_focus()

func _describe(save: Dictionary) -> String:
	return Lang.t("День %d  ·  %s  ·  %s") % [save["day"], Lang.t(save["title"]), Lang.t(Levels.LIST[save["level"]]["name"])]

func _when(save: Dictionary) -> String:
	var shift: int = Time.get_time_zone_from_system()["bias"] * 60
	var at := Time.get_datetime_dict_from_unix_time(int(save["time"]) + shift)
	if Lang.now == "en":  # 03.04 англичане и американцы прочтут по-разному, поэтому месяц словом
		return "%d %s  %02d:%02d" % [at["day"], MONTHS[at["month"] - 1], at["hour"], at["minute"]]
	return "%02d.%02d  %02d:%02d" % [at["day"], at["month"], at["hour"], at["minute"]]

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
