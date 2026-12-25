class_name LoadScreen
extends CanvasLayer
## Список сохранений: открывается из главного меню, с паузы и после поражения.
## Есть и у лавки, и у болота — сверху две доски: чьи показать. Сразу открыты самые свежие.

const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var _menu: Node           # меню под списком: прячем, чтобы стрелки не уходили на его кнопки
var _button: Control      # куда вернуть фокус
var _box: VBoxContainer
var _back: WoodButton
var _rows: Array[Node] = []
var _tabs := {}           # место -> доска

static func open(parent: Node, menu: Node, button: Control) -> void:
	var screen := LoadScreen.new()
	screen._menu = menu
	screen._button = button
	menu.hide()
	parent.add_child(screen)

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает на паузе
	_box = Wood.screen(self, "Загрузить", 14)
	var saves := Saves.list()
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 30)
	for i in Places.LIST.size():
		if saves.any(func(save): return save["place"] == i):
			_tabs[i] = Wood.button(tabs, Places.LIST[i]["name"], 30, Vector2(210, 48))
			_tabs[i].pressed.connect(_show_saves.bind(i))
	if _tabs.size() > 1:
		_box.add_child(tabs)
	else:
		tabs.queue_free()
		_tabs.clear()
	_back = Wood.button(_box, "Назад  [Esc]", 26, Vector2(230, 46))
	_back.pressed.connect(close)
	if saves.is_empty():
		var paper := WoodPaper.new()
		_box.add_child(paper)
		_box.move_child(paper, _back.get_index())
		Wood.text(paper, "Сохранений пока нет: игра сохраняется сама каждое утро", 24, Wood.INK)
		_back.grab_focus()
	else:
		_show_saves(saves[0]["place"])
		_rows[0].grab_focus()

func _show_saves(place: int) -> void:
	for row in _rows:
		row.free()
	_rows.clear()
	for i in _tabs:
		_tabs[i].chosen = i == place
	var saves := Saves.list().filter(func(save): return save["place"] == place)
	var start := saves.filter(func(save): return save["title"] == Places.LIST[place]["start"])
	for save in saves.filter(func(other): return other not in start) + start:   # начало уровня — всегда внизу
		var row := Wood.button(_box, _describe(save), 25, Vector2(790, 52))
		_box.move_child(row, _back.get_index())
		row.carved = false
		row.sway = false
		row.right_text = _when(save)
		row.pressed.connect(func(): Saves.start(get_tree(), save["path"]))
		_rows.append(row)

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
