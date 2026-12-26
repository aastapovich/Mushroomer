extends Node
# Сохранение на болоте: сохранить, загрузить и сравнить. Окна: утро и монеты, Король, свисток, Яга, экран «Загрузить»

var out := ""
var tag := ""
var bad := 0
var g
var hero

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
	for file in DirAccess.get_files_at("user://"):
		if file.ends_with(".cfg"): DirAccess.remove_absolute("user://" + file)
	Global.road_loot = {"gold": 40, "diamond": 2, "red": 1}
	Global.level = Levels.HARD
	Places.start(tree, 1)
	Global.intro_seen = true   # без вступления
	await _opened()
	Tuning.immortal = true
	await call("_" + tag)
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

func _opened() -> void:
	await get_tree().process_frame
	await _wait(1.2)
	g = get_tree().current_scene
	hero = Signals.player
	if g.get("_kikimora_left") != null:
		g._kikimora_left = 1000.0
	g._wanderers.paused = true

func _load(path: String) -> void:
	Global.level = Levels.EASY
	Places.now = -1
	Saves.start(get_tree(), path)
	await _opened()
	_expect(g.scene_file_path == "res://swamp.tscn", "загрузилось болото")
	_expect(Global.level == Levels.HARD and g.cutscene == null, "та же сложность, вступление не повторяется")

func _coins() -> int:
	return get_tree().get_nodes_in_group("road_coins").filter(func(c): return not c._gone).size()

# Утреннее сохранение: день, деньги, покупки, место, монеты на тропе
func _morning() -> void:
	var before := _coins()
	hero.position.x = get_tree().get_nodes_in_group("road_coins")[0].position.x   # кучки лежат наугад: встаёт прямо на первую
	await _until(func(): return _coins() < before, 5.0, "монеты подбираются")
	await _wait(0.5)
	var left := _coins()
	_expect(left < before and left > 10, "часть монет подобрана: %d из %d" % [before - left, before])
	hero.position.x = -1000.0
	g._arrived = true
	g._shadow_seen = true
	g._prank_day = 2
	g.restore_day(2, 0)
	g.set_upgrades({"sword": 2, "basket": 1})
	await _wait(0.3)
	left = _coins()
	var gold: int = g.get_node("UI/HUD").gold_count
	g.get_node("Manager").save_morning()
	_expect(FileAccess.file_exists("user://swamp_autosave_0.cfg") and not FileAccess.file_exists("user://autosave_0.cfg"), "у болота свои файлы")
	var x: float = hero.position.x
	await _load("user://swamp_autosave_0.cfg")
	_expect(g.current_day == 2, "второй день: %d" % g.current_day)
	var found: int = g.get_node("UI/HUD").gold_count - gold   # пока сцена открывалась, мог поднять то, что под ногами
	_expect(found >= 0 and found < 5 and _coins() + found == left, "монет на тропе и в кармане столько же: %d и %d, поднял %d" % [left, _coins(), found])
	_expect(absf(hero.position.x - x) < 40.0, "герой там же")
	_expect(g.upgrades["sword"] == 2 and g._arrived and g._shadow_seen and g._prank_day == 2, "покупки и отметки на месте")
	_expect(not g.get_node("House/MonsterHouse").is_destroyed and g.get_node("House/MonsterHouse2").dormant, "терем ещё спит")
	await _shot("loaded")
	# «Начать заново» — с первого дня и со вступлением
	get_tree().reload_current_scene()
	await _opened()
	_expect(g.current_day == 1 and not g._arrived and g.upgrades["sword"] == 1 and _coins() > 20, "заново — всё сначала: день %d, монет %d" % [g.current_day, _coins()])

# Терем пал, Король жив и ранен; потом сохранение, пока он падает
func _king() -> void:
	g.restore_day(3, 2)
	var house = g.get_node("House/MonsterHouse2")
	house.take_damage(99999)
	await _until(func(): return is_instance_valid(g.king), 9.0, "Король вышел")
	await _wait(0.3)
	_expect(FileAccess.file_exists("user://swamp_autosave_king.cfg"), "перед боем игра сохранилась сама")
	g.king.health = 400
	_expect(g.get_node("Manager")._save_game(), "ручное сохранение")
	await _load("user://swamp_savegame.cfg")
	_expect(is_instance_valid(g.king) and g.king is LimpingKing and g.king.health == 400, "Король на месте и ранен")
	_expect(g.get_node_or_null("House/MonsterHouse2") == null or g.get_node("House/MonsterHouse2").is_destroyed, "терема нет")
	await _shot("loaded")
	g.king.take_damage(99999)
	_expect(not g.king.alive and g.get_node("Manager")._save_game(), "сохранили, пока он падает")
	await _load("user://swamp_savegame.cfg")
	_expect(g.boss_state == g.Boss.DEFEATED and g.horde == null, "Король пал, войска нет")
	_expect(is_instance_valid(g._whistle_loot), "свисток лежит")

# Свисток на земле, потом в кармане
func _whistle() -> void:
	g.restore_day(4, 2)
	g.get_node("House/MonsterHouse2").collapse()
	g.boss_state = g.Boss.DEFEATED
	g._king_fell_day = 4
	g._drop_whistle(Vector2(-1500.0, 600.0))
	await _wait(1.0)
	g.get_node("Manager")._save_game()
	await _load("user://swamp_savegame.cfg")
	_expect(is_instance_valid(g._whistle_loot) and absf(g._whistle_loot.position.x + 1500.0) < 90.0, "свисток там же")
	hero.position.x = g._whistle_loot.position.x
	await _until(func(): return g.has_whistle, 3.0, "подобрал")
	g.get_node("Manager")._save_game()
	await _load("user://swamp_savegame.cfg")
	_expect(g.has_whistle and not is_instance_valid(g._whistle_loot) and g._king_fell_day == 4, "свисток в кармане")

# Бой с Ягой: в ступе, без ступы, после победы
func _yaga() -> void:
	g.restore_day(4, 2)
	g.get_node("House/MonsterHouse2").collapse()
	g.boss_state = g.Boss.DEFEATED
	g.has_whistle = true
	hero.position.x = 0.0
	g.call_yaga()
	var full: int = g.yaga.full_health
	_expect(FileAccess.file_exists("user://swamp_autosave_yaga.cfg"), "перед боем игра сохранилась сама")
	g.yaga.health = full - 100
	g.get_node("Manager")._save_game()
	await _load("user://swamp_savegame.cfg")
	_expect(is_instance_valid(g.yaga) and g.yaga.health == full - 100 and g.yaga.look.in_mortar, "Яга в ступе, здоровье то же")
	g.yaga.health = roundi(full * 0.3)
	g.get_node("Manager")._save_game()
	await _load("user://swamp_savegame.cfg")
	_expect(g.yaga.health == roundi(full * 0.3) and not g.yaga.look.in_mortar and g.yaga._high == 0.0, "вторая половина боя — без ступы")
	g.yaga.global_position.x = hero.global_position.x + 260.0
	await _wait(0.5)
	await _shot("on_foot")
	g.yaga.take_damage(99999)
	g._home_day = 15
	await _wait(0.3)
	g.get_node("Manager")._save_game()
	await _load("user://swamp_savegame.cfg")
	_expect(g.yaga_state == g.YagaState.BEATEN and not is_instance_valid(g.yaga) and g._home_day == 15, "после победы Яги нет, день возвращения помнит")

# Самый длинный список: все файлы у обоих уровней
func _screen() -> void:
	var manager = g.get_node("Manager")
	for path in [Saves.MANUAL, Saves.KING, Saves.YAGA, Saves.MORNING % 0, Saves.MORNING % 1, Saves.MORNING % 2]:
		manager._save_game(Saves.at(path, 1))
	Places.start(get_tree(), 0)
	Global.intro_seen = true
	await _opened()
	_expect(g.scene_file_path == "res://game.tscn", "лавка")
	manager = g.get_node("Manager")
	for path in [Saves.MANUAL, Saves.KING, Saves.HORDE, Saves.MORNING % 0, Saves.MORNING % 1, Saves.MORNING % 2]:
		manager._save_game(path)
	_expect(Saves.list().size() == 13, "тринадцать сохранений: %d" % Saves.list().size())
	get_tree().change_scene_to_file("res://UI/MainMenu/main.tscn")
	await _wait(1.0)
	var menu := get_tree().current_scene
	menu._on_load_pressed()
	await _wait(0.8)
	var screen: LoadScreen = menu.get_children().filter(func(n): return n is LoadScreen)[0]
	_expect(screen._rows.size() == 6 and screen._tabs[0].chosen and screen._rows[0].has_focus(), "свежие — у лавки")
	await _shot("shop")
	screen._tabs[1].pressed.emit()
	await _wait(0.5)
	_expect(screen._rows.size() == 7 and screen._tabs[1].chosen, "доска болота")
	_expect("Начало болота" in screen._rows[6].text, "начало — внизу")
	_expect(screen._back.get_global_rect().end.y < 715.0, "всё влезло: %d" % screen._back.get_global_rect().end.y)
	await _shot("swamp")
	screen._rows[0].pressed.emit()
	await _opened()
	_expect(g.scene_file_path == "res://swamp.tscn", "со списка болота — на болото")

func _until(what: Callable, seconds: float, why: String) -> void:
	var left := seconds
	while left > 0.0 and not what.call():
		await get_tree().process_frame
		left -= get_process_delta_time()
	_expect(what.call(), why)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)

# «Выход» в паузе переспрашивает: остаться, сохранить и выйти, выйти так
func _leave() -> void:
	var box: Control = g.pause_menu.get_node("Background/Container")
	var asks := func(): return g.pause_menu.get_children().filter(func(c): return c is LeaveScreen and not c.is_queued_for_deletion())
	g._toggle_pause()
	await _wait(0.3)
	for button in ["QuitButton", "MenuButton"]:
		box.get_node(button).pressed.emit()
		await _wait(0.4)
		_expect(asks.call().size() == 1 and get_tree().current_scene == g, button + ": сначала вопрос")
		_expect(get_viewport().gui_get_focus_owner().text == "Остаться", "выбрано «Остаться»")
		await _shot(button)
		if button == "QuitButton":
			Lang._apply("en")
			await _wait(0.3)
			await _shot("quit_en")
			Lang._apply("ru")
		var esc := InputEventAction.new()
		esc.action = "ui_cancel"
		esc.pressed = true
		Input.parse_input_event(esc)
		await _wait(0.3)
		_expect(asks.call().is_empty() and box.visible and get_tree().paused, "Esc — остались на паузе")
	var path := Saves.at(Saves.MANUAL, 1)
	_expect(not FileAccess.file_exists(path), "пока не сохраняли")
	box.get_node("MenuButton").pressed.emit()
	await _wait(0.2)
	asks.call()[0].find_children("*", "WoodButton", true, false)[1].pressed.emit()
	await _wait(1.0)
	_expect(FileAccess.file_exists(path), "сохранил")
	_expect(get_tree().current_scene.scene_file_path.contains("MainMenu") and not get_tree().paused, "и вышел в меню")
