extends Node
# Заставка «Изба»: -- out=папка name=имя lang=ru|en [esc=секунда] [space] [every=шаг]
# Снимает главные мгновения; esc — пропуск посреди сценки, space — пробел каждые 0,35 с, every — снимок через равное время

const MARKS := [2.0, 5.0, 9.2, 10.6, 11.3, 12.1, 12.7, 13.5, 15.0, 15.8, 16.4, 18.6, 22.4, 25.3]  # секунды от начала: часы, мысль, муха, нос, злится, надулся, дует, доволен, опять, смирился, шмыгнул, рукав, решился, палка
var opt := {}
var bad := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	_go.call_deferred()

func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	Lang._apply(opt.lang)
	Global.intro_seen = false
	tree.change_scene_to_file("res://game.tscn")
	while tree.current_scene == null or not ("cutscene" in tree.current_scene) or tree.current_scene.cutscene == null:
		await tree.process_frame
	var g = tree.current_scene
	var health = Signals.shop.health if "health" in Signals.shop else 0
	var scene = g.cutscene
	var ended := [false]
	scene.finished.connect(func(): ended[0] = true)
	var marks: Array = MARKS.duplicate()
	if opt.has("every"): marks = range(1, int(22.0 / float(opt.every))).map(func(i): return i * float(opt.every))
	if opt.has("esc") or opt.has("space"): marks = []
	var t := 0.0
	var press := 0.0
	var home_end := 0.0
	while not ended[0] and t < 60.0:
		await tree.process_frame
		t += get_process_delta_time()  # время игры: с --fixed-fps снимки не сбивают движение
		var home: bool = scene.get_children().any(func(c): return c is Izba)
		if not home and home_end == 0.0 and t > 0.5: home_end = t
		if not marks.is_empty() and t >= marks[0]:
			RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
			tree.root.get_texture().get_image().save_png("%s/%s_%04.1f.png" % [opt.out, opt.name, marks.pop_front()])
		if opt.has("esc") and t >= float(opt.esc): _key("ui_cancel")
		if opt.has("space") and t - press > 0.35:
			press = t
			_key("ui_accept")
		if home_end > 0.0 and not opt.has("esc") and not opt.has("space"): _key("ui_cancel")  # лес уже проверен раньше
	await tree.create_timer(1.0, true).timeout
	if not ended[0]: _fail("сценка не закончилась")
	if g.cutscene != null: _fail("игра думает, что сценка идёт")
	if not g.find_children("*", "Izba", true, false).is_empty() or get_tree().root.find_children("*", "Izba", true, false).size() > 0: _fail("изба осталась в памяти")
	if "health" in Signals.shop and Signals.shop.health != health: _fail("лавку побили за время сценки")
	print("%s изба кончилась на %.1f с, всё на %.1f с, лавка %s, кадров в секунду %d" % [opt.name, home_end, t, health, Engine.get_frames_per_second()])
	print("DONE %s bad=%d" % [opt.name, bad])
	tree.quit()

func _fail(what: String) -> void:
	bad += 1
	print("FAIL ", what)

func _key(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
