extends Node
# Как начинаются уровни: «Игра» — всегда первый, болото — из «Загрузить», когда до него дошли; «Начало болота» не стирается

var out := ""
var tag := ""
var bad := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("name="): tag = a.substr(5)
	_go.call_deferred()

func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	Lang._apply("ru")
	await _flow()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

func _flow() -> void:
	var menu := await _menu()
	_expect(menu.get_node("CanvasLayer/Load").disabled, "загружать пока нечего")
	menu._on_start_pressed()
	await _wait(0.4)
	_expect(_levels(menu) != null, "«Игра» — сразу выбор сложности")
	await _shot("levels")
	await _press("ui_cancel")
	_expect(_levels(menu) == null and menu.get_node("CanvasLayer").visible, "Esc — снова меню")
	menu._on_start_pressed()
	await _wait(0.4)
	Global.level = Levels.HARD
	_levels(menu).chosen.emit()
	var game := await _scene("res://game.tscn")
	_expect(Places.now == 0, "началась лавка")
	_expect(not FileAccess.file_exists(START), "болота ещё нет")
	Tuning.testing = true
	game._on_horde_finished()
	_expect(not FileAccess.file_exists(START), "проба не считается")
	Tuning.testing = false
	game._on_horde_finished()
	_expect(FileAccess.file_exists(START), "войско разбито — есть «Начало болота»")
	Global.road_loot = {"gold": 37, "diamond": 2, "red": 1}
	Saves.keep_start(1)   # дошёл по монетам до темноты
	_forget()
	var swamp := await _from_start("1")
	_expect(swamp.start_day == 1 and swamp.current_day == 1, "болото с первого дня")
	_expect(Global.level == Levels.HARD, "сложность та же")
	_expect(swamp.get_node("UI/HUD").gold_count == 37, "собранное по пути при нём")
	_expect(swamp.cutscene != null, "идёт вступление")
	swamp.cutscene.finished.emit()
	await _wait(0.3)
	swamp.current_day = 3
	swamp.get_node("Manager").save_morning()
	_forget()
	Saves.start(get_tree(), Saves.list()[0]["path"])   # утро; игру между делом закрывали
	swamp = await _scene("res://swamp.tscn")
	_expect(swamp.current_day == 3, "загрузилось утро")
	swamp.player.lives = 0
	swamp.player.take_damage(99999)
	await _wait(0.2)
	menu = await _scene("res://UI/MainMenu/main.tscn")
	_expect(menu.get_node("CanvasLayer/Load").has_focus(), "после гибели выбрано «Загрузить»")
	Places.start(get_tree(), 0)   # новая история болото не стирает
	game = await _scene("res://game.tscn")
	_forget()
	swamp = await _from_start("2")
	_expect(swamp.current_day == 1 and swamp.get_node("UI/HUD").gold_count == 37, "болото с нуля, и монеты с дороги не пропали")

const START := "user://swamp_autosave_start.cfg"

# Как будто игру закрыли и открыли снова
func _forget() -> void:
	Global.road_loot = {}
	Global.level = Levels.EASY

func _from_start(what: String) -> Node:
	var menu := await _menu()
	menu._on_load_pressed()
	await _wait(0.5)
	var screen: LoadScreen = menu.get_children().filter(func(n): return n is LoadScreen)[0]
	await _shot("load" + what)
	screen._rows.back().pressed.emit()
	return await _scene("res://swamp.tscn")

func _menu() -> Node:
	return await _scene("res://UI/MainMenu/main.tscn", true)

func _scene(path: String, change := false) -> Node:
	if change:
		get_tree().change_scene_to_file(path)
		await get_tree().process_frame
	var left := 15.0
	while left > 0.0 and (get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path):
		await get_tree().process_frame
		left -= get_process_delta_time()
	_expect(left > 0.0, "открылась сцена " + path)
	await _wait(0.6)
	return get_tree().current_scene

func _levels(menu: Node) -> LevelScreen:
	var found := menu.get_children().filter(func(n): return n is LevelScreen and not n.is_queued_for_deletion())
	return found[0] if found else null

func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(0.1)
	await _wait(0.2)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)
