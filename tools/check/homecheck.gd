extends Node
# Возвращение домой. После первого уровня (first…): новый дом, стол, лавка за окном и сразу болото.
# После второго (ru16x9, 4x3, esc): изба с крыльцом, куры, стол и кнопки. leave — уход с болота

const MARKS := [2.4, 4.5, 6.5, 8.5, 14.0, 15.15, 15.6, 16.7, 17.8, 18.9, 20.3, 21.0, 21.6, 23.0, 25.3, 26.2, 28.6, 29.6, 30.2, 31.6, 33.0]
const TABLE_MARKS := [3.6, 6.0, 7.2, 8.4, 9.4, 10.4, 11.4]  # от начала сценки за столом
var out := ""
var tag := ""
var slid := 0.0
var moods := []       # что было на лице по порядку
var closeup := 0.0    # сколько длился крупный план
var trills := 0
var honk := []        # как громко кричали гуси: самое тихое и самое громкое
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
	if tag.begins_with("leave"):
		await _leave()
		print("DONE %s bad=%d" % [tag, bad])
		tree.quit()
		return
	if tag.begins_with("first"):
		await _first()
		print("DONE %s bad=%d" % [tag, bad])
		tree.quit()
		return
	var back := tag == "esc"
	Home.go(tree, 2)
	while not tree.current_scene is HomeScene:
		await tree.process_frame
	var scene: HomeScene = tree.current_scene
	var time := 0.0
	var marks := MARKS.duplicate()
	while not scene._asking and time < 50.0:
		await tree.process_frame
		time += get_process_delta_time()
		_watch_feet(scene)
		if tag == "esc" and time > 17.0 and scene._world.visible: scene.skipped = true
		if marks and time >= marks[0]:
			await _shot("%04.1f" % marks.pop_front())
	_expect(slid < 0.3, "у двери перебирает ногами, а не едет: %.1f с" % slid)
	print("  чувства: %s, трелей %d, крупно %.1f с" % [moods, trills, closeup])
	if not tag.ends_with("esc"):
		print("  гуси, дБ: %s" % [honk])
		_expect(honk.size() == 2 and honk[1] > -14.0, "слышно гусей")
		_expect(closeup > 3.5 and "scared" in moods and "joy" in moods and trills > 1, "испуг, крупный план, радость и птицы")
	print("  до кнопок %.1f с, кадров в секунду %d" % [time, Engine.get_frames_per_second()])
	_expect(scene._asking, "появились кнопки")
	if tag != "esc":
		_expect(scene._home == 2 and scene._hens.get_child_count() == 2, "изба с крыльцом и две курочки")
	await get_tree().create_timer(1.0).timeout
	await _shot("table")
	var izba: Izba = scene.find_children("*", "Izba", true, false)[0]
	_expect(izba.dressed and izba.hour == 3, "красная рубашка, три часа")
	izba._do_wipe()   # новая рубашка и в движении
	await get_tree().create_timer(0.75).timeout
	await _shot("wipe")
	await get_tree().create_timer(1.6).timeout
	var event := InputEventAction.new()
	event.action = "ui_cancel" if back else "ui_accept"
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().create_timer(0.1).timeout
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await get_tree().create_timer(2.6).timeout
	if back:
		_expect(tree.current_scene.scene_file_path == HomeScene.MENU, "«Вернуться» — меню")
	else:
		await _shot("next")
		await get_tree().create_timer(3.4).timeout
		_expect(tree.current_scene.scene_file_path == HomeScene.MENU, "после «Продолжение следует» — меню")
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

# Сколько секунд герой ехал, не шагая
func _watch_feet(scene: HomeScene) -> void:
	if moods.is_empty() or moods[-1] != scene._face.mood:
		moods.append(scene._face.mood)
	trills = scene._forest.trills
	if scene._honk and scene._honk.playing:
		honk = [minf(scene._honk.volume_db, honk[0] if honk else 0.0), maxf(scene._honk.volume_db, honk[1] if honk else -99.0)]
	if scene._world.visible and Sounds._self._music_name != "":
		_expect(false, "во дворе играет музыка: " + Sounds._self._music_name)
		Sounds._self._music_name = ""
	if scene.get_child(2) is HomeShot:
		var was := closeup
		closeup += get_process_delta_time()
		for at in [0.3, 1.2, 2.2, 3.9]:
			if was < at and closeup >= at:
				_shot("face_%.1f" % at)
	if scene._fright <= 0.0 and absf(scene._walk_to - scene._hero.position.x) > 1.0 and scene._body.get_node("AnimationPlayer").current_animation != "Walk":
		slid += get_process_delta_time()

# Первый раз: добыча с дороги при нём, рубаха прежняя, кнопок нет, дальше болото
func _first() -> void:
	var tree := get_tree()
	Global.road_loot = {"gold": 31, "diamond": 2, "red": 1}
	Home.go(tree, 1)
	while not tree.current_scene is HomeScene:
		await tree.process_frame
	var scene: HomeScene = tree.current_scene
	var time := 0.0
	var marks := MARKS.duplicate()
	var izba: Izba = null
	var shown := 0.0
	var table := TABLE_MARKS.duplicate()
	var asked := false
	var hopped := {}   # что подпрыгнуло от шагов лавки
	var steps := 0
	while tree.current_scene == scene and time < 60.0:
		await tree.process_frame
		if not is_instance_valid(scene): break
		time += get_process_delta_time()
		asked = asked or scene._asking
		_watch_feet(scene)
		if tag == "first_esc" and time > 5.0: scene.skipped = true
		if izba == null:
			if marks and time >= marks[0]: await _shot("%04.1f" % marks.pop_front())
			var found := scene.find_children("*", "Izba", true, false)
			if found:
				izba = found[0]
				_expect(scene._home == 1 and not izba.dressed and izba.hour == 2, "новый дом, прежняя рубаха, два часа")
		elif is_instance_valid(izba):
			shown += get_process_delta_time()
			if izba._hut.visible:
				for name in izba.HOPS:
					if izba._parts.has(name) and izba._parts[name].position.y < izba._parts[name].get_meta("home").y - 1.0: hopped[name] = true
				if steps < 14 and izba._force > 0.9 and izba._since > 0.12 and izba._since < 0.16 or steps % 2 == 1 and izba._since > 0.3:
					await _shot("step_%02d" % steps)
					steps += 1
			if table and shown >= table[0]: await _shot("table_%04.1f" % table.pop_front())
	_expect(slid < 0.3, "у двери перебирает ногами, а не едет: %.1f с" % slid)
	print("  чувства: %s, трелей %d, крупно %.1f с" % [moods, trills, closeup])
	if not tag.ends_with("esc"):
		_expect(closeup > 3.5 and "scared" in moods and "joy" in moods and trills > 1, "испуг, крупный план, радость и птицы")
	print("  до болота %.1f с, за столом %.1f" % [time, shown])
	_expect(not asked, "кнопок нет")
	if tag != "first_esc":
		_expect(hopped.size() == Izba.HOPS.size() - 1, "подпрыгнуло не всё: %s" % [hopped.keys()])   # стол один из двух
	_expect((shown > 0.0) != (tag == "first_esc"), "стол показали, а по Esc — нет")
	await get_tree().create_timer(2.5).timeout
	_expect(tree.current_scene.scene_file_path == "res://swamp.tscn" and Places.now == 1, "дальше болото")
	_expect(tree.current_scene.get_node("UI/HUD").gold_count >= 31, "добыча при нём")
	_expect(FileAccess.file_exists("user://swamp_autosave_start.cfg"), "начало болота сохранено")
	await _shot("swamp")

# Яга удрала: страница «Домой / Остаться». Остался — уходит сам на рассвете 15-го дня
func _leave() -> void:
	var tree := get_tree()
	tree.change_scene_to_file("res://swamp.tscn")
	await tree.create_timer(1.5).timeout
	var swamp = tree.current_scene
	if swamp.cutscene: swamp.cutscene.skipped = true
	while swamp.cutscene: await tree.process_frame
	for screen in swamp.get_children():
		if screen is StoryScreen: screen.queue_free()
	tree.paused = false
	swamp.yaga_state = swamp.YagaState.BEATEN
	swamp._ending = 0.3
	await tree.create_timer(1.5).timeout
	var pages := swamp.get_children().filter(func(c): return c is StoryScreen)
	_expect(pages.size() == 1, "страница «Болото уснуло»")
	await _shot("page")
	if pages: pages[0]._choices[1].pressed.emit()
	await tree.create_timer(1.0).timeout
	_expect(swamp._home_day == 15 and swamp.cutscene == null, "остался до 15-го дня: %d" % swamp._home_day)
	swamp._home_day = swamp.current_day
	await tree.create_timer(0.5).timeout
	_expect(swamp.cutscene is SwampFarewell, "лавка прощается")
	var time := 0.0
	var shot := 0
	while is_instance_valid(swamp) and tree.current_scene == swamp and time < 50.0:
		await tree.process_frame
		time += get_process_delta_time()
		if tag == "leave_esc" and time > 6.0 and is_instance_valid(swamp) and is_instance_valid(swamp.cutscene): swamp.cutscene.skipped = true
		if time > shot * 1.5 + 2.5:
			_shot("%02d" % shot)
			shot += 1
	print("  прощание %.1f с" % time)
	await tree.process_frame
	_expect(tree.current_scene is HomeScene, "дома")

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)

func _shot(what: String) -> void:
	RenderingServer.force_draw()
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
