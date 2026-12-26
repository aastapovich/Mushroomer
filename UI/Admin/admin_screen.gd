class_name AdminScreen
extends CanvasLayer
## Админская панель: числа игры таблицами и проверка. Игроки о ней не знают: открывается
## из настроек тайным словом (settings_screen.gd). Только по-русски, оформление нарочно простое.
## Что можно менять и пределы — в Globals/tuning.gd.

signal closed

const TITLE := "Админская панель"
const WORD := "LUKYAN"
const SETTINGS := "user://settings.cfg"

const BACK := Color(0.11, 0.12, 0.14)
const FIELD := Color(0.18, 0.2, 0.23)
const LINE := Color(0.36, 0.4, 0.46)
const TEXT := Color(0.9, 0.91, 0.93)
const PALE := Color(0.58, 0.62, 0.68)
const CHANGED := Color(1.0, 0.83, 0.35)   # отличается от того, что в коде
const WRONG := Color(1.0, 0.42, 0.36)
const GOOD := Color(0.55, 0.9, 0.55)
const WIDTH := 1200.0
const HINT := "Белое — как в игре, жёлтое — изменено, красное — ошибка. Числа действуют после «Утвердить»"

var _fields := {}      # имя числа -> LineEdit
var _picks := {}       # pick.Имя -> кнопка с вариантом звука
var _values := {}      # имя числа -> разобранное значение; ошибочных здесь нет
var _errors := {}      # имя числа -> что не так
var _names := {}       # имя числа -> «Гриб, скорость»
var _tabs: TabContainer
var _status: Label
var _load_old: Button
var _load_new: Button
var _dirty: bool = false      # есть неутверждённые правки
var _warned: bool = false     # о них уже предупредили

static func is_shown() -> bool:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	return cfg.get_value("game", "admin", false)

static func remember(shown: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("game", "admin", shown)
	cfg.save(SETTINGS)

func _ready() -> void:
	layer = 13
	process_mode = PROCESS_MODE_ALWAYS  # работает на паузе
	var back := ColorRect.new()
	back.color = BACK
	back.theme = _plain_theme()
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	back.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_tabs)
	_build_fighters(_add_tab("Герой и враги"))
	_build_upgrades(_add_tab("Улучшения"))
	for page in Tuning.PAGES:
		var column_of_page := _add_tab(page)
		_build_page(column_of_page, page)
		if page == "Удары":
			_build_hand(column_of_page)
	_build_sounds(_add_tab("Звуки"))
	_build_tests(_add_tab("Проверка"))
	_status = _add_label(column, "", TEXT, 17)
	_status.custom_minimum_size.y = 26
	_status.clip_text = true
	_build_buttons(column)

	_fill(Tuning.edits)
	_dirty = false
	_fields["hero.speed"].grab_focus()
	_tabs.tab_changed.connect(func(_tab): _say(HINT, PALE))
	_say(HINT, PALE)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	if is_queued_for_deletion():
		return
	if _dirty and not _warned:
		_warned = true
		_say("Правки не утверждены. Ещё раз «Закрыть» или Esc — выйти без них", CHANGED)
		return
	Sounds.refresh()  # пробовали музыку, но не утвердили
	closed.emit()
	queue_free()

# ─── Вкладки ─────────────────────────────────────────────────────────────────

func _add_tab(text: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = text
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_tabs.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 5)
	scroll.add_child(column)
	return column

func _add_grid(parent: Node, columns: int, gap: int = 16) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", 0)
	parent.add_child(grid)
	return grid

func _build_fighters(column: Node) -> void:
	var grid := _add_grid(column, Tuning.COLUMNS.size())
	for title in Tuning.COLUMNS:
		_add_label(grid, title, PALE)
	for row in Tuning.TABLE:
		_add_label(grid, row[0]).custom_minimum_size.x = 190
		for i in range(1, row.size()):
			if row[i] == "":
				_add_label(grid, "—", LINE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			else:
				_add_field(grid, row[i], "%s, %s" % [row[0], Tuning.COLUMNS[i].to_lower()], 176)
	column.add_child(HSeparator.new())
	_add_rows(column, Tuning.MORE, "")

func _build_page(column: Node, page: String) -> void:
	_add_label(column, Tuning.PAGES[page][0], PALE, 16)
	_add_rows(column, Tuning.PAGES[page][1], page + ". ")

# Рука, которую поймал урок: посмотреть, подвинуть, забыть. Действует сразу, без «Утвердить»
func _build_hand(column: Node) -> void:
	column.add_child(HSeparator.new())
	_add_label(column, "Рука игрока. Её ловит урок перед первым днём, потом середина сама идёт за нажатиями. Кнопки действуют сразу", PALE, 16)
	var lines: Array[Label] = []
	var show_hand := func():
		for i in 2:
			var trap := Hand.window(i + 2)
			lines[i].text = "%s удар: урок %.2f, сейчас %.2f, ловушка %.2f–%.2f с" % [["Второй", "Третий"][i], Hand.base[i], Hand.center[i], trap.x, trap.y]
		lines[2].text = "Урок %s. Удачных серий после него: %d" % ["пройден" if Hand.learned else "не пройден, числа общие", Hand.wins]
	for i in 2:
		var row := _add_row(column)
		var line := _add_label(row, "")
		line.custom_minimum_size.x = 560
		lines.append(line)
		for knob in [["Раньше", -0.01], ["Позже", 0.01]]:
			_add_button(row, knob[0], func():
				Hand.shift(i + 2, knob[1])
				show_hand.call())
	lines.append(_add_label(column, ""))
	var last := _add_row(column)
	_add_button(last, "Забыть руку", func():
		Hand.forget()
		show_hand.call())
	var board := _add_button(last, "", func(): pass)
	board.toggle_mode = true
	board.button_pressed = Tuning.show_combo
	var show_state := func(on: bool): board.text = "Показывать ловушки в игре: %s" % ("да" if on else "нет")
	show_state.call(Tuning.show_combo)
	board.toggled.connect(func(on: bool):
		Tuning.show_combo = on
		show_state.call(on))
	show_hand.call()

# Строчки «надпись, число» в два столбца
func _add_rows(column: Node, rows: Array, prefix: String) -> void:
	var grid := _add_grid(column, 4)
	for row in rows:
		_add_label(grid, row[0]).custom_minimum_size.x = 330
		_add_field(grid, row[1], prefix + row[0], 220 if Tuning.is_list(row[1]) else 176)

func _build_upgrades(column: Node) -> void:
	_add_label(column, "По пять чисел, для 1-го, 2-го… 5-го уровня. Между ними запятая. Цены — для среднего уровня сложности, округляются до 5", PALE, 16)
	var grid := _add_grid(column, 4, 22)
	for title in ["Улучшение", "Прибавка", "Цена", "Красные алмазы"]:
		_add_label(grid, title, PALE)
	for row in Tuning.UPGRADES:
		var id: String = "up.%s." % row[1]
		var money := "золото" if Tuning.money(row[1]) == "gold" else "кости"
		_add_label(grid, row[0]).custom_minimum_size.x = 200
		_add_field(grid, id + "step", row[0] + ", прибавка", 290)
		_add_field(grid, id + "price", "%s, цена (%s)" % [row[0], money], 340, "  " + money)
		_add_field(grid, id + "red", row[0] + ", красные алмазы", 220)

# Громкость и вариант всех звуков, три столбца сверху вниз
func _build_sounds(column: Node) -> void:
	_add_label(column, "Децибелы: на 6 меньше — вдвое тише. «>» или Enter — послушать. Крайняя кнопка — другой звук, правый щелчок — назад", PALE, 16)
	var row := _add_row(column)
	row.theme = _plain_theme(14, 0.0)  # мелко, зато все звуки видны без прокрутки
	row.add_theme_constant_override("separation", 40)
	var sounds := Sounds.VOLUME.keys()
	var tall := ceili(sounds.size() / 3.0)
	for i in 3:
		var grid := _add_grid(row, 4, 6)
		for sound: String in sounds.slice(i * tall, (i + 1) * tall):
			var id := "sound." + sound
			var title := sound.replace("_", " ")
			_add_label(grid, title, TEXT if Sounds.has(sound) else LINE, 14).custom_minimum_size.x = 150
			var edit := _add_edit(grid, 70, "", false)
			edit.add_theme_constant_override("minimum_character_width", 0)  # иначе поле шире, чем просили
			_wire(id, edit, title)
			var listen := func():
				Sounds.try_out(sound, _values.get(id, Sounds.db(sound)), _values.get("pick." + sound, 0))
			edit.text_submitted.connect(func(_text): listen.call())
			var button := _add_button(grid, ">", listen)
			button.focus_mode = Control.FOCUS_NONE  # Tab ведёт сразу к следующему числу
			button.set_meta(Sounds.OWN_SOUND, true)
			button.disabled = not Sounds.has(sound)
			_add_pick(grid, sound, title, listen)

# Кнопка, которая перебирает варианты звука и сразу их играет
func _add_pick(parent: Node, sound: String, title: String, listen: Callable) -> void:
	var id := "pick." + sound
	var numbers := Sounds.variants(sound).keys()
	var step := func(by: int):
		_values[id] = numbers[posmod(numbers.find(_values[id]) + by, numbers.size())]
		_dirty = true
		_warned = false
		_show_pick(id)
		_say("%s: %s. Всего вариантов, кроме звука игры: %d" % [title, _picks[id].text, numbers.size() - 1], TEXT)
		listen.call()
	var button := _add_button(parent, "—", step.bind(1))
	button.custom_minimum_size.x = 78
	button.focus_mode = Control.FOCUS_NONE
	button.set_meta(Sounds.OWN_SOUND, true)
	button.disabled = numbers.is_empty()
	if numbers.is_empty():
		return
	numbers.append(0)
	numbers.sort()
	_picks[id] = button
	button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			step.call(-1))

func _show_pick(id: String) -> void:
	_picks[id].text = "вар %d" % _values[id] if _values[id] > 0 else "игра"
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		_picks[id].add_theme_color_override(state, CHANGED if _values[id] > 0 else TEXT)

func _build_tests(column: Node) -> void:
	_add_label(column, "Начать игру с нужного места. Такая игра ничего не сохраняет, настоящие сохранения не тронет", PALE, 16)
	var start := _add_row(column)
	_add_label(start, "С дня")
	var day := _add_edit(start, 70, "7")
	_add_label(start, "улучшения куплены до уровня")
	var level := _add_edit(start, 60, "3")
	var hard := [Global.level]
	var hardness := _add_button(start, "", func(): pass)
	var show_hardness := func(): hardness.text = "Сложность: %s" % Levels.LIST[hard[0]]["name"].to_lower()
	hardness.pressed.connect(func():
		hard[0] = (hard[0] + 1) % Levels.LIST.size()
		show_hardness.call())
	show_hardness.call()
	var place := [1 if _game() and _game().scene_file_path == Places.LIST[1]["scene"] else 0]
	var where := _add_button(start, "", func(): pass)
	var show_where := func(): where.text = "Место: %s" % Places.LIST[place[0]]["name"].to_lower()
	where.pressed.connect(func():
		place[0] = (place[0] + 1) % Places.LIST.size()
		show_where.call())
	show_where.call()
	_add_button(start, "Начать", func(): _start_test(day, level, hard[0], place[0]))

	var game := _game()
	_add_label(column, "В той игре, что сейчас на паузе. Нажмёшь что-нибудь отсюда — и она тоже перестанет сохраняться" if game
		else "Остальное работает только во время игры: поставь её на паузу и открой панель оттуда", PALE, 16)
	var things := _add_row(column)
	for thing in [["+500 золота", "gold", 500], ["+500 костей", "bones", 500], ["+20 алмазов", "diamond", 20],
			["+5 красных", "red", 5], ["+10 звёзд", "skill", 10]]:
		_add_test(things, thing[0], func(): _give(thing[1], thing[2]))
	var events := _add_row(column)
	_add_test(events, "Дать лазер", func():
		game.player.unlock_laser()
		game.player.notify_laser()
		_say("Лазер заряжен. Нужны ещё звёзды: %d" % game.player.laser_cost, GOOD))
	_add_test(events, "Сразу ночь", func():
		if game.skip_to_night():
			_say("Ночь началась, скелеты вышли из леса. До лавки им идти %d секунд" % roundi(game._walk_time()), GOOD)
		else:
			_say("Сейчас и так ночь", CHANGED))
	_add_test(events, "Вызвать Короля", func():
		if game.call_king():
			_say("Король вышел недалеко от Лукьяна", GOOD)
		else:
			_say("Король в этой игре уже выходил", CHANGED))
	if game and "odd" in game:
		var nights := _add_row(column)
		for night in [["Ночь: папоротник", OddNights.Kind.FERN], ["Ночь: гроза", OddNights.Kind.STORM], ["Ночь: туман", OddNights.Kind.FOG]]:
			_add_test(nights, night[0], func():
				game.odd.try_now(night[1])
				_say("Началась. Закрой панель и смотри", GOOD))
		var weather := _add_row(column)
		for sky in [["Дождь", OddNights.Kind.RAIN], ["Утренний туман", OddNights.Kind.MIST]]:
			_add_test(weather, sky[0], func():
				game.odd.try_now(sky[1])
				_say("Начинается. Закрой панель и смотри", GOOD))
	var shields := _add_row(column)
	_add_switch(shields, "Лукьян неуничтожим", Tuning.immortal, func(on: bool): Tuning.immortal = on)
	_add_switch(shields, "Лавка не рушится", Tuning.strong_shop, func(on: bool): Tuning.strong_shop = on)

# ─── Проверка ────────────────────────────────────────────────────────────────

# Игра, из которой открыли панель. В главном меню её нет
func _game() -> Node:
	var scene := get_tree().current_scene
	return scene if scene and scene.has_method("retune") else null

func _start_test(day: LineEdit, level: LineEdit, hard: int, place: int = 0) -> void:
	for ask in [[day, 1, 30, "День"], [level, 0, Balance.MAX_LEVEL, "Уровень улучшений"]]:
		var text: String = ask[0].text.strip_edges()
		if not text.is_valid_int() or text.to_int() < ask[1] or text.to_int() > ask[2]:
			_say("%s — число от %d до %d" % [ask[3], ask[1], ask[2]], WRONG)
			ask[0].grab_focus()
			return
	Tuning.from_day = day.text.to_int()
	Tuning.from_upgrades = level.text.to_int()
	Global.level = hard
	Global.intro_seen = true
	Global.load_on_start = false
	get_tree().paused = false
	Places.now = place
	get_tree().change_scene_to_file(Places.LIST[place]["scene"])

func _give(money: String, count: int) -> void:
	var hud: GameHUD = _game().get_node("UI/HUD")
	hud.load_state({"gold": hud.gold_count, "diamond": hud.diamond_count, "killed": hud.killed_count,
		"bones_bank": hud.bones_bank_count, "skill": hud.skill_count, "red": hud.red_count}.merged(
		{"bones_bank" if money == "bones" else money: count + (hud.skill_count if money == "skill" else hud.balance(money))}, true))
	_say("Теперь золота %d, костей %d, алмазов %d, красных %d, звёзд %d" % [hud.gold_count, hud.bones_bank_count,
		hud.diamond_count, hud.red_count, hud.skill_count], GOOD)

# Любая подсказка из «Проверки» портит игру: дальше она не сохраняется
func _add_test(parent: Node, text: String, action: Callable) -> Button:
	var button := _add_button(parent, text, func():
		Tuning.testing = true
		action.call())
	button.disabled = _game() == null
	return button

func _add_switch(parent: Node, text: String, on: bool, action: Callable) -> void:
	var button := _add_test(parent, "", func(): pass)
	button.toggle_mode = true
	button.button_pressed = on
	var show_state := func(now: bool): button.text = "%s: %s" % [text, "да" if now else "нет"]
	show_state.call(on)
	button.toggled.connect(func(now: bool):
		action.call(now)
		show_state.call(now))

# ─── Числа ───────────────────────────────────────────────────────────────────

func _add_field(parent: Node, id: String, title: String, width: float, note: String = "") -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	parent.add_child(box)
	var edit := _add_edit(box, width, "")
	_add_label(box, Tuning.limits_text(id) + note, PALE, 13).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wire(id, edit, title)

func _wire(id: String, edit: LineEdit, title: String) -> void:
	_fields[id] = edit
	_names[id] = title
	edit.text_changed.connect(func(_text):
		_dirty = true
		_warned = false
		_check(id)
		_describe(id))
	edit.focus_entered.connect(_describe.bind(id))

func _check(id: String) -> void:
	var result := Tuning.check(id, _fields[id].text)
	_errors.erase(id)
	_values.erase(id)
	var color := TEXT
	if result.has("error"):
		_errors[id] = result["error"]
		color = WRONG
	else:
		_values[id] = result["value"]
		if result["value"] != Tuning.code(id):
			color = CHANGED
	_fields[id].add_theme_color_override("font_color", color)
	_fields[id].add_theme_color_override("font_selected_color", color)

# Строка внизу: что это за число, каким оно было и до каких пор его можно менять
func _describe(id: String) -> void:
	if _errors.has(id):
		_say("%s. %s" % [_names[id], _errors[id]], WRONG)
		return
	var text := "%s. В игре: %s. Можно: %s" % [_names[id], Tuning.write(Tuning.code(id)), Tuning.limits_text(id)]
	if Tuning.NOTES.has(id):
		text += ". " + Tuning.NOTES[id]
	_say(text, TEXT)

func _fill(numbers: Dictionary) -> void:
	for id in _fields:
		_fields[id].text = Tuning.write(numbers[id] if numbers.has(id) else Tuning.code(id))
		_check(id)
	for id in _picks:
		_values[id] = numbers.get(id, 0)
		_show_pick(id)
	_dirty = true
	_warned = false
	_load_new.disabled = not FileAccess.file_exists(Tuning.NEW)
	_load_old.disabled = not FileAccess.file_exists(Tuning.OLD)

# Пока есть ошибка, ничего не применяем, даже верные числа
func _all_right() -> bool:
	if _errors.is_empty():
		return true
	var id: String = _errors.keys()[0]
	for tab in _tabs.get_children():
		if tab.is_ancestor_of(_fields[id]):
			_tabs.current_tab = tab.get_index()
	_fields[id].grab_focus()
	_say("Сначала исправь красное. %s. %s" % [_names[id], _errors[id]], WRONG)
	return false

func _approve() -> void:
	if not _all_right():
		return
	var before := Tuning.edits
	if not Tuning.approve(_values):
		_dirty = false
		_say("Менять нечего: игра уже идёт с этими числами", PALE)
		return
	Tuning.refresh(get_tree(), before)
	Sounds.refresh()
	_fill(Tuning.edits)
	_dirty = false
	_say("Утверждено, числа действуют. Прежние лежат в Old", GOOD)

func _load(path: String, title: String) -> void:
	_fill(Tuning.read(path))
	_say("Загружено из %s. Чтобы числа заработали, нажми «Утвердить»" % title, CHANGED)

func _copy() -> void:
	if not _all_right():
		return
	var text := Tuning.report(_values)
	if text == "":
		_say("Копировать нечего: все числа как в игре", PALE)
		return
	DisplayServer.clipboard_set(text)
	_say("Скопировано отличий: %d. Вставь их в разговор с Claude" % text.split("\n").size(), GOOD)

func _build_buttons(column: Node) -> void:
	var row := _add_row(column)
	_add_button(row, "Утвердить", _approve)
	_add_gap(row)
	_add_label(row, "Загрузить из файла:", PALE)
	_load_new = _add_button(row, "New", func(): _load(Tuning.NEW, "New"))
	_load_old = _add_button(row, "Old", func(): _load(Tuning.OLD, "Old"))
	_add_button(row, "Как в игре", func():
		_fill({})
		_say("Числа из самой игры. Чтобы они заработали, нажми «Утвердить»", CHANGED))
	_add_gap(row)
	_add_button(row, "Скопировать числа", _copy)
	_add_button(row, "Папка с файлами", func(): OS.shell_open(ProjectSettings.globalize_path("user://")))
	_add_gap(row)
	_add_button(row, "Закрыть  [Esc]", close)

# ─── Простое оформление ──────────────────────────────────────────────────────

func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)

func _add_row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	return row

func _add_gap(row: Node) -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)

func _add_label(parent: Node, text: String, color: Color = TEXT, letters: int = 18) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", letters)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _add_button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _add_edit(parent: Node, width: float, text: String, enter_goes_on: bool = true) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = text
	edit.custom_minimum_size.x = width
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.select_all_on_focus = true
	edit.context_menu_enabled = false
	edit.keep_editing_on_text_submit = not enter_goes_on
	if enter_goes_on:
		edit.text_submitted.connect(func(_text):  # Enter — к следующему числу
			var next := edit.find_next_valid_focus()
			if next:
				next.grab_focus())
	parent.add_child(edit)
	return edit

func _plain_theme(letters: int = 18, pad: float = 5.0) -> Theme:
	var plain := Theme.new()
	plain.default_font = ThemeDB.fallback_font
	plain.default_font_size = letters
	for kind in ["Button", "LineEdit"]:
		plain.set_stylebox("normal", kind, _box(FIELD, LINE, pad))
		plain.set_stylebox("focus", kind, _box(Color.TRANSPARENT, CHANGED, pad))
		plain.set_color("font_color", kind, TEXT)
		plain.set_font("font", kind, ThemeDB.fallback_font)
		plain.set_font_size("font_size", kind, letters)
	var lighter := {"hover": 0.08, "pressed": 0.16, "hover_pressed": 0.2}
	for state in lighter:
		plain.set_stylebox(state, "Button", _box(FIELD.lightened(lighter[state]), LINE, pad))
		plain.set_color("font_%s_color" % state, "Button", Color.WHITE)
	plain.set_color("font_focus_color", "Button", Color.WHITE)
	plain.set_stylebox("disabled", "Button", _box(BACK, FIELD, pad))
	plain.set_color("font_disabled_color", "Button", LINE)
	plain.set_stylebox("read_only", "LineEdit", _box(BACK, FIELD, pad))  # не виден, но высоту поля считают и по нему
	plain.set_color("caret_color", "LineEdit", TEXT)
	plain.set_color("font_selected_color", "LineEdit", Color.WHITE)
	plain.set_color("selection_color", "LineEdit", Color(0.25, 0.42, 0.62))
	plain.set_stylebox("panel", "TabContainer", _box(BACK, LINE, 14))
	plain.set_stylebox("tab_selected", "TabContainer", _box(FIELD.lightened(0.1), LINE))
	plain.set_stylebox("tab_unselected", "TabContainer", _box(BACK, FIELD))
	plain.set_stylebox("tab_hovered", "TabContainer", _box(FIELD, LINE))
	plain.set_stylebox("tab_focus", "TabContainer", _box(Color.TRANSPARENT, CHANGED))
	plain.set_color("font_selected_color", "TabContainer", Color.WHITE)
	plain.set_color("font_unselected_color", "TabContainer", PALE)
	plain.set_color("font_hovered_color", "TabContainer", TEXT)
	plain.set_font("font", "TabContainer", ThemeDB.fallback_font)
	plain.set_font_size("font_size", "TabContainer", 19)
	plain.set_constant("outline_size", "TabContainer", 0)
	plain.set_font("font", "Label", ThemeDB.fallback_font)
	return plain

func _box(fill: Color, edge: Color, pad: float = 7.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = maxf(pad, 12.0)
	box.content_margin_right = maxf(pad, 12.0)
	box.content_margin_top = pad * 0.6
	box.content_margin_bottom = pad * 0.6
	return box
