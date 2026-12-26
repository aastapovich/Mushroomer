extends Node
# Урок перед первым днём и серия ударов в самой игре. lesson — урок целиком, look… — его вид на других экранах,
# menu… — «Обучение» в главном меню и филин ночью, series — ловушки в бою: вовремя, рано, поздно, частое нажатие, подстройка под руку и запись

var out := ""
var tag := ""
var bad := 0
var g
var hero
var strikes := []       # какие удары достали
var gaps := []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("name="): tag = a.substr(5)
	_go.call_deferred()

func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	Lang._apply("en" if "_en" in tag else "ru")
	Global.level = Levels.MEDIUM
	Global.intro_seen = true
	if tag.begins_with("menu"):
		await _menu()
		print("DONE %s bad=%d" % [tag, bad])
		tree.quit()
		return
	tree.change_scene_to_file("res://game.tscn")
	await _wait(1.0)
	g = tree.current_scene
	hero = g.player
	hero.touched.connect(func(s): strikes.append(s))
	hero.judged.connect(func(s, gap, v): gaps.append([s, snappedf(gap, 0.001), v]))
	if tag == "series":
		await _fight()
	elif tag == "lesson":
		await _lesson()
	elif tag == "round":
		await _round()
	else:
		await _look()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

# «Обучение»: сразу урок без заставки, а после него снова меню. Потом обычная игра: ночью ухает филин
func _menu() -> void:
	var tree := get_tree()
	const MENU := "res://UI/MainMenu/main.tscn"
	tree.change_scene_to_file(MENU)
	await _wait(1.2)
	tree.current_scene.get_node("CanvasLayer/Training").grab_focus()
	await _wait(0.6)
	await _shot("menu")
	tree.current_scene.get_node("CanvasLayer/Training").pressed.emit()
	await _wait(1.0)
	g = tree.current_scene
	_expect(g.get("cutscene") is Lesson, "начался урок")
	await _until(func(): return g.cutscene._key == "walk")
	await _shot("lesson")
	_key(KEY_ESCAPE)
	await _wait(1.0)
	_expect(tree.current_scene.scene_file_path == MENU and not Global.only_lesson and not tree.paused, "после урока снова меню")
	await _shot("back")
	Global.intro_seen = true   # заставка тут не нужна
	tree.change_scene_to_file("res://game.tscn")
	await _wait(1.0)
	g = tree.current_scene
	_expect(g.cutscene == null, "обычная игра уроком не начинается")
	_expect(not _owl_heard(), "днём филин молчит")
	g.skip_to_night()
	await _wait(2.5)
	g.owl.next_in = 0.0
	await _wait(0.2)
	_expect(_owl_heard(), "ночью ухает филин")

func _owl_heard() -> bool:
	return Sounds._self._last.keys().any(func(s): return s.begins_with("Филин") or s.begins_with("Сова"))

func _start() -> Lesson:
	g.play_lesson()
	return g.cutscene

# Каждая надпись на этом экране; потом Esc
func _look() -> void:
	var lesson := _start()
	await _until(func(): return lesson._key == "walk")
	await _wait(0.3)
	for key in Lesson.KEYS:
		lesson._write(Lesson.KEYS[key][0], Lesson.COLORS[0], Lesson.KEYS[key][1])
		await _wait(0.3)
		await _shot("key_" + key)
	lesson._write(Lesson.TASKS[1], Lesson.COLORS[1], Lesson.HIT_KEY, true)
	await _wait(0.3)
	await _shot("task")
	lesson._write(Lesson.COMES, Lesson.COLORS[0])
	await _wait(0.3)
	await _shot("comes")
	_key(KEY_ESCAPE)
	await _wait(0.6)
	_expect(g.cutscene == null and not is_instance_valid(lesson) and get_tree().paused, "Esc: урока нет, открылось задание")
	_expect(not Hand.learned and Hand.base[0] == Hand.USUAL, "рука прежняя")
	await _shot("after")

# Урок целиком: паузы 0,20 и 0,40 у стоячего, 0,24 и 0,44 у подходящего; по разу машет по воздуху и бьёт меньше, чем просят
func _lesson() -> void:
	var home: float = hero.global_position.x
	var lesson := _start()
	lesson.wait = Vector2(0.3, 0.4)
	lesson.read = 0.6
	lesson.rest = 0.4
	await _until(func(): return lesson._key == "walk")
	await _wait(0.3)
	await _shot("0_walk")
	_expect(not g.get_node("UI").visible and hero.combo_free, "игра спрятана")
	await _hold_till(["left"], func(): return lesson._key != "walk")
	await _until(func(): return lesson._key == "run")
	await _hold_till(["right", "run"], func(): return lesson._key != "run")
	await _until(func(): return lesson._key == "block")
	await _wait(0.3)
	await _shot("1_block")
	await _hold_till(["block"], func(): return lesson._key != "block")
	await _until(func(): return lesson._key == "slide")
	Input.action_press("right")
	await _wait(0.3)
	await _hold(["block"], 0.1)
	Input.action_release("right")
	await _until(func(): return lesson._sign.text == Lesson.TASKS[0])
	_press()                   # скелета ещё нет
	await _wait(0.3)
	_expect(lesson._bones == null and lesson.made == 0, "ударил, пока никого нет: не считается")
	var few := true
	var air := true
	while lesson._sign.text != Lesson.BALL[0]:
		if lesson._bones == null:
			await get_tree().process_frame
			continue
		var bones = lesson._bones
		var walk: bool = lesson.kind == "walk"
		var need: int = lesson.need
		var made: int = lesson.made
		await _wait(0.2)
		if walk and air and need == 2:   # далеко: серия по воздуху
			air = false
			await _burst(2, 0.2, 0.0)
			await _wait(1.0)
			_expect(lesson._bones == bones and lesson.made == 0, "по воздуху: не считается, скелет идёт дальше")
			await _shot("2_air")
		if walk and made > 0:            # дойдёт поскорее
			bones.global_position.x = hero.global_position.x + 105.0 * lesson._side
		while walk and is_instance_valid(bones) and absf(bones.global_position.x - hero.global_position.x) > 80.0:
			await get_tree().process_frame
		if made == 1 and walk: await _shot("3_walk_%d" % need)
		if made == 1 and not walk and need == 2:   # ушёл от скелета — стрелка зовёт назад
			await _hold(["left"], 1.2)
			await _wait(1.4)
			_expect(lesson._arrow.modulate.a == 1.0 and lesson._arrow.scale.x == 1.0, "стрелка показывает на скелета")
			await _shot("7_arrow")
			while absf(bones.global_position.x - hero.global_position.x) > 70.0:
				Input.action_press("right")
				await get_tree().process_frame
			Input.action_release("right")
			await _wait(0.4)
			_expect(lesson._arrow.modulate.a == 0.0, "дошёл — стрелки нет")
		if few and need == 3:
			few = false
			await _burst(2, 0.2, 0.0)
		else:
			await _burst(need, 0.24 if walk else 0.2, 0.44 if walk else 0.4)
		while lesson._bones == bones:
			await get_tree().process_frame
		if made == 1 and not walk:
			await _wait(0.25)
			await _shot("4_done_%d" % need)
	await _wait(0.8)
	await _shot("5_ball")
	while lesson._sign.text != Lesson.LAST:   # промахнулся — бросает ещё
		await _hold(["super_atack"], 0.1)
		await _wait(1.0)
	await _wait(3.0)
	print("  вторые ", lesson.seconds if is_instance_valid(lesson) else "", "  рука ", Hand.base, Hand.loose, "  ловушки ", Hand.window(2), Hand.window(3))
	_expect(Hand.learned and absf(Hand.base[0] - 0.22) < 0.03 and absf(Hand.base[1] - 0.42) < 0.03, "рука поймана")
	_expect(absf(hero.global_position.x - home) < 5.0 and not hero.combo_free and g.cutscene == null, "герой снова у лавки")
	var hud = g.get_node("UI/HUD")
	_expect(hud.diamond_count == 0 and hud.killed_count == 0 and hud.bones_bank_count == 0 and Global.sceleton_count >= 0, "урок ничего не подарил")
	await _shot("6_first_day")
	Hand.start()
	_expect(Hand.learned and absf(Hand.base[1] - 0.42) < 0.03, "рука записана")

func _fight() -> void:
	var dummy: Node2D = Lesson.SKELETON.instantiate()
	hero.global_position.x = 2150.0
	dummy.position = Vector2(2224.0, 618.0)
	g.get_node("Mobs").add_child(dummy)
	dummy.max_health = 1000000
	dummy.health = 1000000
	dummy.set_physics_process(false)
	dummy.disable_hit_box.disabled = true
	dummy.anim_flip.flip_h = true
	Tuning.show_combo = true
	for i in 2: await _series(0.25, 0.25)   # разогрев: искры и цифры грузятся в первый раз
	Hand.forget()
	_expect(Hand.window(2).is_equal_approx(Vector2(0.15, 0.35)), "сразу после урока ловушка широкая: %s" % Hand.window(2))
	await _series(0.25, 0.25)
	_expect(strikes == [1, 2, 3], "вовремя: %s %s" % [strikes, gaps])
	await _shot("board")
	await _series(0.12, 0.25)
	_expect(not 2 in strikes and gaps[0][2] == -1, "рано: %s %s" % [strikes, gaps])
	await _series(0.45, 0.25)
	_expect(not 3 in strikes and gaps[0][2] == 1, "поздно: %s %s" % [strikes, gaps])
	await _series(0.25, 0.5)
	_expect(2 in strikes and not 3 in strikes, "третий поздно: %s %s" % [strikes, gaps])
	Hand.wins = Balance.COMBO_WINS
	var halves := []
	for level in 3:
		Global.level = level
		halves.append(roundi((Hand.window(2).y - Hand.window(2).x) * 500.0))
	_expect(halves == [80, 55, 40], "сузилась по сложности: %s" % [halves])
	Global.level = Levels.MEDIUM
	Hand.center = [0.12, 0.12] as Array[float]
	Hand.base = [0.12, 0.12] as Array[float]
	await _series(0.12, 0.12)
	_expect(strikes == [1, 2, 3], "быстрее палки: %s %s" % [strikes, gaps])
	Hand.forget()
	for i in 12: Hand.caught(2, 0.29)
	for i in 12: Hand.caught(3, 0.34)
	_expect(is_equal_approx(Hand.center[0], 0.29) and is_equal_approx(Hand.center[1], 0.30) and Hand.wins == 12, "середина идёт за рукой, но недалеко: %s" % [Hand.center])
	Hand.forget()
	for every in [0.1, 0.13]:
		strikes.clear()
		for i in int(4.0 / every):
			_press()
			await _wait(every)
		_expect(not 2 in strikes, "колотит раз в %.2f с: первых %d, вторых %d" % [every, strikes.count(1), strikes.count(2)])
		await _wait(0.8)

	await _on_the_run()

# Шаг держат, не отпуская: герой останавливается только на сам удар, серия на ходу не рвётся
func _on_the_run() -> void:
	Hand.forget()
	while hero.state != hero.MOVE or not hero.atack_cooldown or hero.waits:
		await get_tree().process_frame
	Input.action_press("right")
	for count in [1, 3]:
		await _wait(0.6)
		strikes.clear()
		var stood := [0.0]
		var watch := func(): stood[0] += get_physics_process_delta_time() if hero.velocity.x == 0.0 else 0.0
		get_tree().physics_frame.connect(watch)
		await _burst(count, 0.25, 0.25)
		await _wait(0.8)
		get_tree().physics_frame.disconnect(watch)
		_expect(strikes == range(1, count + 1), "на ходу ударов: %s" % [strikes])
		_expect(stood[0] < (0.3 if count == 1 else 0.85), "стоял %.2f с" % stood[0])
		_expect(hero.disable_hit_box.disabled, "палка больше не бьёт")
	Input.action_release("right")

# Круговой удар: третье нажатие держат. Отпустил — обычный третий
func _round() -> void:
	Hand.forget()
	get_tree().process_frame.connect(_notice_stall)
	hero.forgot.connect(func(strike): print("  серия забыта на ", strike, " в ", Time.get_ticks_msec()))
	hero.struck.connect(func(from): print("  героя ударили из ", from, ", он в ", hero.global_position.x))
	for turn in 6:
		var hold: float = [0.08, 0.35, 0.35, 0.12, 0.35, 0.35][turn]   # на третьем круге без снимков: они тормозят игру
		var free_at := 0
		hero.global_position.x = 2150.0
		hero.anim.flip_h = false
		hero.flip_atack_collision.rotation_degrees = 0
		hero.get_node("Camera2D").reset_smoothing()
		var foes := []
		for x in [72.0, -100.0, 260.0]:
			var bones: Node2D = Lesson.SKELETON.instantiate()
			bones.position = Vector2(2150.0 + x, 618.0)
			g.get_node("Mobs").add_child(bones)
			bones.max_health = 1000
			bones.health = 1000
			bones.set_physics_process(false)
			foes.append(bones)
		await _wait(1.2)
		strikes.clear()
		gaps.clear()
		var saw := [false]
		await _burst(2, 0.25, 0.0)
		while (hero.waits != 3 or hero.since_press() < 0.25) and hero.since_press() < 1.5:
			await get_tree().process_frame
		if hero.waits != 3: print("  серия пропала: ждёт %d, состояние %d, прошло %.2f, %s, в %d" % [hero.waits, hero.state, hero.since_press(), hero.animation.current_animation, Time.get_ticks_msec()])
		Input.action_press("atack")
		hero.note_press()
		var from := Time.get_ticks_msec()
		var shots := 0
		while Time.get_ticks_msec() - from < 1200 or hero.state != hero.MOVE and Time.get_ticks_msec() - from < 4000:   # игра могла притормозить
			await get_tree().process_frame
			if Time.get_ticks_msec() - from > hold * 1000.0: Input.action_release("atack")
			if hero.state == hero.ROUND:
				if not saw[0]: print("  круговой через ", Time.get_ticks_msec() - from, " мс")
				saw[0] = true
				free_at = 0
				if turn == 1 and shots < 6 and hero.animation.current_animation_position > shots * 0.055:
					await _shot("%d" % shots)
					shots += 1
			elif saw[0] and free_at == 0:
				free_at = Time.get_ticks_msec() - from
		var lost := foes.map(func(b): return 1000 - b.health)
		print("  держал %.2f: удары %s, урон %s, паузы %s" % [hold, strikes, lost, gaps])
		if hold < 0.2:
			_expect(not saw[0] and strikes == [1, 2, 3] and lost == [30, 0, 0], "отпустил: обычный третий")
		else:
			_expect(saw[0] and strikes == [1, 2] and lost == [15 + hero.round_damage, hero.round_damage, 0], "держит: круговой, досталось и тому, кто сзади")
		_expect(turn == 1 or hero.disable_hit_box.disabled and hero.state == hero.MOVE and free_at < 800, "герой свободен через %d мс" % free_at)
		for b in foes: b.queue_free()
		await _wait(0.4)
	await _round_alone()
	await _round_chased()
	_expect(get_tree().current_scene.find_children("*", "RoundStrike", true, false).is_empty(), "круг растаял")

var _frame_at: int = 0

# Кадр длиннее 90 мс: игрок заметит рывок, а серия может сорваться
func _notice_stall() -> void:
	var now := Time.get_ticks_msec()
	if _frame_at and now - _frame_at > 90:
		print("  рывок %d мс в %d: скелетов %d, лезут %d" % [now - _frame_at, now, get_tree().get_nodes_in_group("skeletons").size(),
			get_tree().get_nodes_in_group("skeletons").filter(func(k): return k.rig.has_meta(Climb.RISING)).size()])
	_frame_at = now

# Перед героем никого: враг только за спиной, вокруг пусто, или герой при этом идёт
func _round_alone() -> void:
	for way in ["сзади", "пусто", "на ходу", "спиной и на ходу"]:
		hero.global_position.x = 2150.0
		hero.anim.flip_h = false
		hero.flip_atack_collision.rotation_degrees = 0
		var bones: Node2D = null
		if way.contains("з") or way.contains("спиной"):
			bones = Lesson.SKELETON.instantiate()
			bones.position = Vector2(2050.0, 618.0)
			g.get_node("Mobs").add_child(bones)
			bones.max_health = 1000
			bones.health = 1000
			bones.set_physics_process(false)
		await _wait(1.0)
		strikes.clear()
		gaps.clear()
		if way.contains("ходу"): Input.action_press("right")
		await _burst(2, 0.25, 0.0)
		while (hero.waits != 3 or hero.since_press() < 0.25) and hero.since_press() < 1.5:
			await get_tree().process_frame
		Input.action_press("atack")
		hero.note_press()
		var saw := false
		var from := Time.get_ticks_msec()
		while Time.get_ticks_msec() - from < 900:
			await get_tree().process_frame
			if Time.get_ticks_msec() - from > 350: Input.action_release("atack")
			saw = saw or hero.state == hero.ROUND
		Input.action_release("right")
		_expect(saw, "круговой, когда %s: удары %s, паузы %s" % [way, strikes, gaps])
		if bones:
			print("    урон тому, кто сзади: ", 1000 - bones.health, ", до него ", bones.global_position.x - hero.global_position.x)
			bones.queue_free()
		await _wait(0.3)

# Живой скелет подходит сзади: успеет ли герой до него дотянуться
func _round_chased() -> void:
	var got := []
	for away in [45.0, 60.0, 75.0, 90.0, 110.0, 130.0, 160.0, 190.0]:
		hero.global_position.x = -2150.0
		hero.anim.flip_h = false
		hero.flip_atack_collision.rotation_degrees = 0
		hero.health = hero.max_health
		await _wait(0.8)
		var bones: Node2D = Lesson.SKELETON.instantiate()
		bones.position = Vector2(-2150.0 - away, 618.0)
		g.get_node("Mobs").add_child(bones)
		hero.lives = 5
		var strong: int = bones.health   # обычный скелет: врежется и рассыплется
		var health: int = hero.health
		strikes.clear()
		gaps.clear()
		await _burst(2, 0.25, 0.0)
		while (hero.waits != 3 or hero.since_press() < 0.25) and hero.since_press() < 1.2:
			await get_tree().process_frame
		Input.action_press("atack")
		hero.note_press()
		var saw := false
		var hurt := false
		var log := []
		var from := Time.get_ticks_msec()
		while Time.get_ticks_msec() - from < 900:
			await get_tree().process_frame
			if Time.get_ticks_msec() - from > 350: Input.action_release("atack")
			var now := "%d %s %.2f h%s w%d sp%.1f" % [hero.state, hero.animation.current_animation, hero.animation.current_animation_position if hero.animation.is_playing() else -1.0, hero._held_third, hero.waits, hero.animation.speed_scale]
			if log.is_empty() or log[-1].get_slice(" ", 0) != str(hero.state) or log.size() < 14: log.append(now)
			saw = saw or hero.state == hero.ROUND
			hurt = hurt or hero.state == hero.DAMAGE
		_expect(saw and not hurt, "скелет в %d сзади серию не сбил" % away)
		got.append([away, "круговой" if saw else "сорвался", "ранен" if hurt else "цел", strong - bones.health if is_instance_valid(bones) else strong, strikes.duplicate(), gaps.duplicate(true), "герой потерял %d" % (health - hero.health), log[-1]])
		if is_instance_valid(bones): bones.queue_free()
		await _wait(0.3)
	for line in got: print("скелет идёт сзади: ", line)

# Нажимает три раза с такими паузами и ждёт, чем кончится
func _series(second: float, third: float) -> void:
	while hero.state != hero.MOVE or not hero.atack_cooldown or hero.waits:   # после серии герой отдыхает и удар не принимает
		await get_tree().process_frame
	strikes.clear()
	gaps.clear()
	await _burst(3, second, third)
	await _wait(0.6)

func _burst(count: int, second: float, third: float) -> void:
	var from := Time.get_ticks_usec()
	_press()
	for gap in [second, third].slice(0, count - 1):
		while Time.get_ticks_usec() - from < gap * 1e6:
			await get_tree().process_frame
		from = Time.get_ticks_usec()
		_press()

func _until(ready: Callable) -> void:
	var from := Time.get_ticks_msec()
	while not ready.call():
		await get_tree().process_frame
		if Time.get_ticks_msec() - from > 6000:
			_expect(false, "не дождался")
			return

# Держит, пока игра не заметит: на загрузке кадры идут рывками
func _hold_till(actions: Array, ready: Callable) -> void:
	for action in actions: Input.action_press(action)
	await _until(ready)
	for action in actions: Input.action_release(action)

func _hold(actions: Array, time: float) -> void:
	for action in actions: Input.action_press(action)
	await _wait(time)
	for action in actions: Input.action_release(action)

func _press() -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = "atack"
		event.pressed = down
		Input.parse_input_event(event)

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)

func _wait(time: float) -> void:
	await get_tree().create_timer(time, true, false, true).timeout

func _expect(ok: bool, what: String) -> void:
	print("  ", "ok " if ok else "", what)
	if not ok:
		bad += 1
		print("FAIL ", what)

func _shot(what: String) -> void:
	await get_tree().process_frame
	RenderingServer.force_draw()
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
