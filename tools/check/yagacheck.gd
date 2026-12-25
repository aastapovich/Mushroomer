extends Node
# Баба-яга: полёт, склянки, налёт, падение ступы, бой пешком, бегство; тень на луне, шалость и день боя;
# костяной свисток: подобрал, позвал, избушка идёт на свист Яги, стоит от ответного, Яга подкрепляется, удар обрывает свист

var out := ""
var tag := ""
var bad := 0
var g
var hero
var yaga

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
	Global.road_loot = {"gold": 40, "diamond": 2, "red": 1}
	Global.intro_seen = true   # без вступления
	tree.change_scene_to_file("res://swamp.tscn")
	await _wait(1.5)
	g = tree.current_scene
	hero = Signals.player
	g._kikimora_left = 1000.0
	g._wanderers.paused = true
	_clear()
	g._sky._day_time = 60.0
	g.set_night(false, 0.1)
	hero.position.x = -2000.0
	hero.get_node("Camera2D").reset_smoothing()
	Tuning.immortal = true
	await _wait(0.4)
	match tag:
		"air": await _air()
		"ground": await _on_ground()
		"days": await _days()
		"whistle": await _whistle()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

func _call_her() -> void:
	g.call_yaga()
	yaga = g.yaga
	yaga._dive_left = 1000.0
	yaga._throw_left = 1000.0

# В воздухе: облёт, бросок, склянки, налёт, низко висит, шар и молния достают
func _air() -> void:
	_call_her()
	await _until(func(): return yaga.move == yaga.Move.HOVER, 4.0, "прилетела и кружит")
	await _wait(0.5)
	await _shot("10_hover")
	yaga._throw_left = 0.0
	await _wait(0.33)
	await _shot("11_throw")
	await _until(func(): return not get_tree().get_nodes_in_group("yaga_flasks").is_empty(), 1.0, "склянка полетела")
	await _wait(0.45)
	await _shot("12_flask")
	yaga._throw_left = 1000.0
	Tuning.immortal = false
	for kind in YagaFlask.KINDS:
		await _wait(1.0)
		hero.health = hero.max_health
		hero.dazed_left = 0.0
		hero.poison_left = 0.0
		var x: float = hero.global_position.x
		YagaFlask.toss(g, Vector2(x + 150.0, 420.0), x, kind, 20)
		await _wait(1.45)
		_expect({"poison": hero.poison_left > 0.0, "sleep": hero.dazed_left > 0.0, "fire": hero.health < hero.max_health}[kind], "склянка действует: " + kind)
		await _shot("13_" + kind)
	await _wait(3.0)
	Tuning.immortal = true
	var full: int = yaga.health
	yaga.set_physics_process(false)
	yaga.global_position = Vector2(hero.global_position.x + 250.0, 432.0)
	Bullet.bullet_spawn(g, hero.global_position, 1)
	await _wait(0.35)
	await _shot("14_ball")
	await _wait(0.7)
	_expect(yaga.health < full, "шар достаёт её в воздухе")
	yaga.set_physics_process(true)
	Tuning.immortal = false
	hero.health = hero.max_health
	var hurt := [false]
	yaga._start(yaga.Move.AIM)
	await _wait(0.6)
	await _shot("20_aim")
	await _until(func(): return yaga.move == yaga.Move.DIVE, 1.0, "понеслась")
	await _shot("21_dive0")
	for i in 3:
		await _wait(0.12)
		await _shot("21_dive%d" % (i + 1))
	await _until(func():
		hurt[0] = hurt[0] or hero.health < hero.max_health
		return yaga.move == yaga.Move.LOW, 3.0, "повисла низко")
	_expect(hurt[0], "помело задевает в налёте")
	Tuning.immortal = true
	await _wait(0.5)
	var side := signf(yaga.position.x - hero.position.x)
	hero.position.x = yaga.position.x - side * 60.0
	hero.anim.flip_h = side < 0.0
	hero.flip_atack_collision.rotation_degrees = 0 if side > 0.0 else 180
	full = yaga.health
	await _wait(0.1)
	Input.action_press("atack")
	await _wait(0.8)
	Input.action_release("atack")
	await _shot("22_low")
	_expect(yaga.health < full, "палка достаёт, пока висит низко")

# Ступа разбилась: сидит, ковыляет, хлопает, зовёт, бросает, удирает
func _on_ground() -> void:
	hero.position.x = 1600.0
	hero.get_node("Camera2D").reset_smoothing()
	_call_her()
	await _until(func(): return yaga.move == yaga.Move.HOVER, 4.0, "прилетела")
	yaga.take_magic(99999)
	_expect(yaga.health == yaga.full_health / 2, "первая половина — только ступа")
	await _wait(0.45)
	await _shot("30_crash")
	await _until(func(): return yaga.move == yaga.Move.DAZED, 3.0, "ступа разбилась")
	await _wait(0.7)
	await _shot("31_sit")
	yaga._call_left = 1000.0
	yaga._throw_left = 1000.0
	await _until(func(): return yaga.move == yaga.Move.WALK, 4.0, "встала")
	hero.position.x = yaga.position.x - 230.0
	for i in 3:
		await _wait(0.3)
		await _shot("32_walk%d" % i)
	Tuning.immortal = false
	hero.health = hero.max_health
	await _until(func(): return yaga.move == yaga.Move.WHACK, 4.0, "подошла и замахнулась")
	for i in 7:
		await _wait(0.12)
		await _shot("33_whack%d" % i)
	await _until(func(): return hero.health < hero.max_health, 1.0, "помело ранит")
	Tuning.immortal = true
	await _until(func(): return yaga.move == yaga.Move.WALK, 3.0, "снова идёт")
	yaga._call_left = 0.0
	await _until(func(): return yaga.move == yaga.Move.CALL, 2.0, "зовёт")
	await _wait(0.7)
	await _shot("34_call")
	await _wait(0.9)
	_expect(not get_tree().get_nodes_in_group("kikimoras").is_empty(), "кикимора приплыла на зов")
	yaga._call_left = 1000.0
	hero.position.x = yaga.position.x - 400.0
	await _until(func(): return yaga.move == yaga.Move.WALK, 3.0, "идёт")
	yaga._throw_left = 0.0
	await _wait(0.35)
	await _shot("35_toss")
	await _until(func(): return not get_tree().get_nodes_in_group("yaga_flasks").is_empty(), 2.0, "бросает и пешком")
	yaga.take_magic(99999)
	_expect(g.yaga_state == g.YagaState.BEATEN, "побита")
	await _wait(1.6)
	await _shot("36_flee")
	await _until(func(): return not is_instance_valid(yaga), 8.0, "улетела")

# По дням: тень на луне, шалость не убивает, бой не раньше седьмого дня
func _days() -> void:
	g._arrived = true
	g.current_day = 3
	g.set_night(true, 0.1)
	g.state = g.MORNING
	g._yaga_left = 0.1
	await _wait(0.6)
	_expect(g._shadow_seen, "на третью ночь по луне проносится тень")
	for i in 3:
		await _wait(1.3)
		await _shot("40_shadow%d" % i)
	g.set_night(false, 0.1)
	g.state = g.EVENING
	_clear()
	Tuning.immortal = false
	g.current_day = 5
	hero.lives = 0
	hero.health = 5
	g._yaga_left = 0.1
	await _until(func(): return is_instance_valid(g.yaga) and g.yaga.prank, 2.0, "на пятый день шалит")
	yaga = g.yaga
	await _until(func(): return not is_instance_valid(yaga) or absf(yaga.position.x - hero.position.x) < 170.0, 5.0, "долетела")
	await _shot("41_prank")
	var least := [1000]
	await _until(func():
		least[0] = mini(least[0], hero.health)
		return not is_instance_valid(yaga), 9.0, "пролетела мимо")
	_expect(hero.alive and least[0] == 1, "задела, но не убила: %d" % least[0])
	Tuning.immortal = true
	g._yaga_left = 0.1
	await _wait(0.5)
	_expect(not is_instance_valid(g.yaga), "второй раз за день не шалит")
	g.boss_state = g.Boss.DEFEATED
	g._king_fell_day = 6
	g.current_day = 9
	g._prank_day = 9
	g._yaga_left = 0.1
	await _wait(0.5)
	_expect(g.yaga_state == g.YagaState.AWAY, "на девятый день сама ещё не явилась")
	g.current_day = 10
	g._prank_day = 10
	g._siege_remaining = 0
	await _wait(0.2)
	_expect(g._yaga_left > 30.0, "утром ждёт, пока выберут гриб")
	g._yaga_left = 0.1
	await _until(func(): return g.yaga_state == g.YagaState.HERE, 2.0, "на десятый день прилетает без зова")
	await _wait(0.1)
	_expect(Sounds._self._music_name == "Музыка_Яга" and Sounds._self._music.playing, "музыка боя с Ягой")

# Свисток
func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)

func _whistle() -> void:
	var shop = Signals.shop
	g._siege_remaining = 0
	g._siege_coming = false
	_press("whistle")
	await _wait(0.2)
	_expect(g._whistle_rest <= 0.0, "без свистка не свистнуть")
	hero.position.x = -300.0
	hero.get_node("Camera2D").reset_smoothing()
	g._king_fell_day = g.current_day
	g.boss_state = g.Boss.DEFEATED
	g._whistle_loot = BoneWhistle.drop(g, Vector2(-180.0, 600.0))
	g._whistle_loot.taken.connect(g._on_whistle_taken)
	await _wait(1.6)
	_expect(g.own_goal() == "Король что-то обронил", "цель про находку")
	await _shot("50_lies")
	hero.position.x = g._whistle_loot.position.x   # отлетает наугад
	await _until(func(): return g.has_whistle, 1.0, "подобрал")
	await _wait(0.5)
	await _shot("51_taken")
	hero.position.x = -1500.0
	await _wait(0.2)
	_press("whistle")
	await _wait(0.5)
	_expect(not g._yaga_called, "вдали от лавки не отзывается")
	await _wait(1.3)
	hero.position.x = -300.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(0.2)
	_press("whistle")
	await _wait(0.45)
	await _shot("52_blow")
	_expect(g._yaga_called, "у лавки зовёт")
	await _until(func(): return g.yaga_state == g.YagaState.HERE, 5.0, "прилетела на свист")
	yaga = g.yaga
	yaga._dive_left = 1000.0
	yaga._throw_left = 1000.0
	await _until(func(): return yaga.move == yaga.Move.HOVER, 4.0, "кружит")
	hero.position.x = -1000.0
	hero.get_node("Camera2D").reset_smoothing()
	yaga.position.x = -900.0
	yaga.take_magic(99999)
	await _until(func(): return yaga.move == yaga.Move.WALK, 8.0, "встала")
	yaga.position.x = -900.0
	yaga._call_left = 1000.0
	yaga._throw_left = 1000.0
	yaga._whistle_left = 0.0
	await _until(func(): return yaga.move == yaga.Move.WHISTLE and g.hut.coming(), 2.0, "свистит, избушка встаёт")
	yaga._breath = 100000
	await _wait(0.5)
	await _shot("53_yaga_blows")
	await _until(func(): return g.hut.state == HutWalk.State.GO and shop.global_position.x < -120.0, 6.0, "избушка идёт")
	_expect(not g._near_shop, "на ходу не торгует")
	hero.position.x = -650.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(0.1)
	await _shot("54_hut_walks")
	g._whistle_rest = 0.0
	_press("whistle")
	await _wait(0.3)
	_expect(g.hut.state == HutWalk.State.DOUBT, "на ответный свист остановилась")
	var stood: float = shop.global_position.x
	await _wait(1.2)
	await _shot("55_doubt")
	_expect(is_equal_approx(shop.global_position.x, stood), "стоит")
	yaga.health = 200
	hero.position.x = -1250.0
	await _until(func(): return yaga.health == 350, 9.0, "Яга подкрепилась")
	await _shot("56_visit")
	await _until(func(): return g.hut.state == HutWalk.State.BACK, 3.0, "пошла домой")
	yaga._whistle_left = 1000.0
	hero.position.x = -400.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(1.0)
	await _shot("57_home")
	await _until(func(): return g.hut.state == HutWalk.State.HOME, 8.0, "дома")
	await _wait(0.7)
	_expect(is_zero_approx(shop.global_position.x) and not shop.legs.visible, "села на место")
	hero.position.x = -1000.0
	yaga.position.x = -800.0
	await _until(func(): return yaga.move == yaga.Move.WALK, 4.0, "снова идёт")
	yaga._whistle_left = 0.0
	await _until(func(): return yaga.move == yaga.Move.WHISTLE and g.hut.coming(), 2.0, "свистит снова")
	yaga.take_magic(100)
	_expect(yaga.move == yaga.Move.DAZED and not g.hut.coming(), "удар обрывает свист")
	await _until(func(): return g.hut.state == HutWalk.State.HOME, 4.0, "избушка снова села")
	await _wait(0.8)
	_expect(not shop.legs.visible, "ножки спрятались")

func _clear() -> void:
	for mob in get_tree().get_nodes_in_group("skeletons") + get_tree().get_nodes_in_group("mushrooms"): mob.queue_free()

func _until(done: Callable, limit: float, what: String) -> void:
	var spent := 0.0
	while not done.call():
		if spent >= limit:
			_expect(false, what)
			return
		await get_tree().process_frame
		spent += get_process_delta_time()

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
