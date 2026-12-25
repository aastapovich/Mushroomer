extends Node
# mode=check: каждый русский текст кода и сцен имеет перевод; mode=menu|play|story|trade: снимки

var out := ""
var mode := "check"
var bad := 0
const SKIP_FILES := ["sounds.gd", "sword_sounds.gd", "english.gd", "lang.gd", "story.gd", "langcheck.gd",
	"tuning.gd", "admin_screen.gd", "admin_mark.gd"]  # админскую панель игроки не видят: она только по-русски
var cyr := RegEx.create_from_string("[А-Яа-яЁё]")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("mode="): mode = a.substr(5)
	_go.call_deferred()

func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	print("LOCALE os=%s start=%s" % [OS.get_locale(), Lang.now])
	if mode == "check":
		_check()
	else:
		Lang._apply("ru")
		await call("_" + mode)
	print("DONE %s bad=%d" % [mode, bad])
	tree.quit()

# ── полнота ──
func _check() -> void:
	Lang._apply("en")
	var texts := English.all()
	var used := {}
	var literal := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	for path in _files("res://"):
		var file: String = path.get_file()
		if file in SKIP_FILES: continue
		var n := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			if line.strip_edges().begins_with("#") or line.contains("export_group") or line.contains("Sounds.") or line.contains("ext_resource"): continue
			if path.ends_with(".tscn") and not line.begins_with("text = "): continue
			for m in literal.search_all(line):
				if cyr.search(m.get_string()) == null: continue
				var text = str_to_var(m.get_string())
				if texts.has(text): used[text] = true
				else: print("NOKEY %s:%d %s" % [path, n, text])
	_walk(load("res://UI/Story/story.gd").get_script_constant_map(), texts, used)
	for text in texts:
		if not used.has(text): print("UNUSED ", text)
		var en: String = texts[text]
		if _marks(text) != _marks(en):
			print("MARKS ", text, " | ", en); bad += 1
		if cyr.search(en): print("CYR ", en); bad += 1
		if Lang.t(text) != en: print("LOOKUP ", text); bad += 1
	Lang._apply("ru")
	for text in texts:
		if Lang.t(text) != text: print("RU LEAK ", text); bad += 1
	print("texts=", texts.size())
	var section := ""
	var rows := []
	for line in FileAccess.get_file_as_string("res://Globals/english.gd").split("\n"):
		if line.contains("# ───"): section = line.replace("─", "").replace("#", "").strip_edges()
		var m := literal.search(line)
		if line.begins_with("\t\"") and m and texts.has(str_to_var(m.get_string())):
			var key = str_to_var(m.get_string())
			rows.append([section, key, texts[key]])
	var story := English.story()
	for key in story: rows.append(["История", key, story[key]])
	print("rows=", rows.size())
	var f := FileAccess.open(out + "/texts.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows))
	f.close()

func _marks(s: String) -> Array:
	return RegEx.create_from_string("%(d|s|%)").search_all(s).map(func(m): return m.get_string())

func _walk(value, texts: Dictionary, used: Dictionary) -> void:
	if value is Dictionary:
		for k in value:
			if k != "HERO": _walk(value[k], texts, used)
	elif value is Array:
		for v in value: _walk(v, texts, used)
	elif value is String and cyr.search(value):
		if texts.has(value): used[value] = true
		else: print("NOKEY story: ", value); bad += 1

func _files(dir: String) -> Array:
	var found := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tscn"): found.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d not in ["addons", "tools"]: found.append_array(_files(dir.path_join(d)))
	return found

# ── снимки ──
func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

# Ищет видимую кириллицу и сохраняет экран
func _shot(what: String) -> void:
	RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
	for node in get_tree().root.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree() or not ("text" in node): continue
		var words: String = node.atr(node.text)
		if node is WoodButton: words += " " + node.atr(node.right_text)
		if cyr.search(words) and words.strip_edges() != "Русский":
			print("RUSSIAN on %s: %s" % [what, words]); bad += 1
		if node is Label or node is Button:
			var r: Rect2 = node.get_global_rect()
			var v := get_viewport().get_visible_rect().size
			if node.text != "" and (r.position.x < -1 or r.end.x > v.x + 1): print("WIDE on %s: %s %s" % [what, words, r])
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, mode, what])

func _open(scene: String) -> Node:
	get_tree().change_scene_to_file(scene)
	await _wait(1.2)
	return get_tree().current_scene

func _close(kind) -> void:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if is_instance_of(n, kind): n.close()
	await _wait(0.2)

func _menu() -> void:
	var m = await _open("res://UI/MainMenu/main.tscn")
	m._on_settings_pressed()
	await _wait(0.3)
	var s = m.get_children().filter(func(c): return c is SettingsScreen)[0]
	for tab in ["sound", "combat", "lang"]:
		await _wait(0.3)
		RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
		get_tree().root.get_texture().get_image().save_png("%s/menu_%s_ru.png" % [out, tab])
		if tab != "lang": s._tabs.current_tab += 1
	s.find_children("*", "Button", true, false).filter(func(b): return b.text == "English")[0].pressed.emit()
	await _wait(0.4)
	await _shot("lang_en")
	s._tabs.current_tab = 0
	await _wait(0.3)
	await _shot("settings")
	s._tabs.current_tab = 1
	await _wait(0.3)
	await _shot("combat")
	s.close()
	await _wait(0.4)
	await _shot("main")
	m._on_controls_pressed()
	await _wait(1.0)
	await _shot("controls")
	await _close(StoryScreen)
	m._on_about_pressed()
	await _wait(1.0)
	await _shot("about")
	await _close(StoryScreen)
	m._on_start_pressed()
	await _wait(0.5)
	await _shot("levels")
	await _close(LevelScreen)
	m._on_load_pressed()
	await _wait(0.5)
	await _shot("load")
	var g = await _game()
	for path in [Saves.MANUAL, Saves.KING, Saves.HORDE, Saves.MORNING % 0]: g.get_node("Manager")._save_game(path)
	g._toggle_pause()
	g.get_node("Manager")._on_open_pressed()
	await _wait(0.4)
	await _shot("saves")

func _game(day: int = 1) -> Node:
	Lang._apply("en")
	Global.intro_seen = true
	get_tree().change_scene_to_file("res://game.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await _wait(1.0)
	return get_tree().current_scene

func _play() -> void:
	var g = await _game()
	await _wait(1.0)
	await _shot("day")
	for step in Tutorial.STEPS:
		g._tutorial._label.text = Tutorial.STEPS[step]
		g._tutorial.modulate.a = 1.0
	g.get_node("UI/HUD")._on_boss_health_changed(500, 700)
	g._show_siege_text(Lang.t("Осада отбита!\n+%d 💰   +%d 💎   +%d ♦️   +%d 🏠") % [120, 2, 1, 50] + Lang.t("\nВ лавке открыт %d-й уровень улучшений") % 2)
	g.get_node("UI/HUD").hint("Дар Лунного Шара ещё спит... Разрушь дом монстров")
	await _wait(1.0)
	await _shot("siege")
	g.get_node("UI/HUD")._on_boss_health_changed(0, 700)
	var guide = g.get_node("UI").get_children().filter(func(c): return c is Guide)[0]
	var house = g.get_node("House/MonsterHouse2")
	g.get_node("House/MonsterHouse").queue_free()
	house.awaken()
	house.heart_found = true
	Signals.player.position.x = 2600.0 if house.position.x < 0 else -2600.0
	await _wait(1.8)
	print("GOAL lair: ", guide._goal.atr(guide._goal.text), " | ", guide._time.text, " | ", guide._arrows.map(func(a): return a.text))
	await _shot("guide")
	g._show_siege_text(Lang.t("Ночь %d: скелеты идут!") % 3)
	Signals.player.position.x = 0
	await _wait(2.0)
	g._toggle_pause()
	await _wait(0.4)
	await _shot("pause")
	Lang._apply("ru")
	print("PAUSE ru: ", g.pause_menu._level_label.text)
	Lang._apply("en")
	print("PAUSE en: ", g.pause_menu._level_label.text)
	g._toggle_pause()
	Signals.player.position.x = 5560.0
	await _wait(2.5)
	await _shot("edge")
	g._on_shop_destroyed()
	await _wait(1.2)
	await _shot("defeat")

func _story() -> void:
	var g = await _game()
	g.boss_state = g.Boss.LAST_STAND
	g.get_node("UI/HUD")._on_horde_changed(30, 70)
	await _wait(1.6)
	await _shot("laststand")
	Lang._apply("ru")
	var ru = g._show_story(Story.INTRO)
	await _wait(1.0)
	RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
	get_tree().root.get_texture().get_image().save_png(out + "/story_ru_intro.png")
	print("GOAL button ru: ", ru._button.get_global_rect())
	ru.close()
	Lang._apply("en")
	await _wait(0.2)
	for pair in {"intro": Story.INTRO, "house": Story.FIRST_HOUSE, "lair": Story.KING_LAIR, "ending": Story.ENDING}:
		var screen = g._show_story({"intro": Story.INTRO, "house": Story.FIRST_HOUSE, "lair": Story.KING_LAIR, "ending": Story.ENDING}[pair])
		await _wait(1.0)
		await _shot(pair)
		screen.close()
		await _wait(0.2)
	g._play_intro()
	await _wait(4.2)
	await _shot("izba")  # Лукьян дома, мысль облачком
	while g.cutscene.get_children().any(func(c): return c is Izba):
		g.cutscene._next = true
		await get_tree().process_frame
	await _wait(1.5)
	for i in 5:
		g.cutscene.say(Story.INTRO_SCENE[i])
		g.cutscene._type.kill()
		g.cutscene._caption.visible_ratio = 1.0
		await _wait(0.15)
		if i in [0, 4]: await _shot("scene%d" % i)

func _trade() -> void:
	var g = await _game()
	g.boss_state = g.Boss.DEFEATED
	g.sieges_won = 1
	g.get_node("UI/HUD").load_state({"gold": 900, "diamond": 9, "bones_bank": 900, "skill": 9, "red": 5})
	g.set_upgrades({"basket": 2, "sword": 5, "walls": 1})
	await _shot("sign")
	g.open_trade()
	await _wait(0.5)
	var t = g.get_children().filter(func(c): return c is TradeScreen)[0]
	for tab in ["hero", "weapon", "shop"]:
		t.show_tab(tab)
		await _wait(0.3)
		await _shot(tab)
	for id in t._buttons:
		t._show_about(id)
		print("ABOUT %s: %s  [%s]" % [id, t._about.atr(t._about.text), t._buttons[id].right_text])
		if cyr.search(t._about.atr(t._about.text)): bad += 1
