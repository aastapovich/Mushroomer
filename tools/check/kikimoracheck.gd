extends Node
# Кикимора: каждое окно — одна гадость. Крадёт, держит, бьёт; от удара всё роняет и удирает; уходит в воду сама

var out := ""
var tag := ""
var bad := 0
var g
var hero
var kik: Kikimora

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
	g._kikimora_left = 1000.0   # выпускаем сами
	g._raid_left = 1000.0
	g._crow_left = 1000.0
	g._shop_crow_left = 1000.0
	g._wanderers.paused = true
	for mob in tree.get_nodes_in_group("skeletons"): mob.queue_free()
	hero.position.x = 1500.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(0.6)
	match tag:
		"coins": await _coins()
		"legs": await _legs()
		"pocket": await _pocket()
		"claws": await _claws()
		"raid", "raid4x3": await _raid()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

func _coins() -> void:
	g.current_day = 1   # автор мог оставить в сцене другой start_day
	_expect(g.kikimora_plans().is_empty(), "в первый день только смотрит")
	g.current_day = 2
	_expect(g.kikimora_plans() == [Kikimora.Plan.COINS], "на второй день — монеты с тропы")
	kik = g.send_kikimora(Kikimora.Plan.COINS)
	await _wait(0.45)
	await _shot("1_rise")
	await _until(func(): return kik.loot >= 2, 5.0, "собирает монеты")
	await _shot("2_steals")
	var had: int = kik.loot
	var before := _coins_near()
	kik.take_damage(20)
	_expect(kik.loot == 0, "от удара всё выронила")
	await _wait(0.3)
	await _shot("3_hit")
	_expect(_coins_near() >= before + had, "монеты вернулись на тропу")
	await _until(func(): return not is_instance_valid(kik), 6.0, "удрала в воду")
	kik = g.send_kikimora(Kikimora.Plan.COINS)   # а теперь никто не мешает
	await _until(func(): return not is_instance_valid(kik), 10.0, "с добычей тоже уходит")

func _legs() -> void:
	g.current_day = 3
	_expect(Kikimora.Plan.LEGS in g.kikimora_plans(), "на третий день — ноги")
	kik = g.send_kikimora(Kikimora.Plan.LEGS)
	await _until(func(): return hero.held_left > 0.0, 3.0, "схватила")
	await _shot("1_holds")
	var stood: float = hero.position.x
	Input.action_press("right")
	await _wait(0.5)
	_expect(absf(hero.position.x - stood) < 2.0, "идти нельзя")
	Input.action_release("right")
	await _strike("палка достаёт её в воде")
	Input.action_press("right")
	await _wait(0.9)
	_expect(hero.position.x > stood + 10.0, "ударил — отпустила")
	Input.action_release("right")
	await _until(func(): return not is_instance_valid(kik), 4.0, "ушла под воду")
	kik = g.send_kikimora(Kikimora.Plan.LEGS)
	await _until(func(): return hero.held_left > 0.0, 3.0, "схватила второй раз")
	await _until(func(): return hero.held_left <= 0.0 or not is_instance_valid(kik), 3.0, "сама отпустила")
	Input.action_press("right")
	stood = hero.position.x
	await _wait(1.6)
	_expect(hero.position.x > stood + 40.0, "после этого снова идёт")
	Input.action_release("right")

func _pocket() -> void:
	g.current_day = 4
	_expect(Kikimora.Plan.POCKET in g.kikimora_plans(), "на четвёртый день — карман")
	var hud = g.get_node("UI/HUD")
	var gold: int = hud.gold_count
	kik = g.send_kikimora(Kikimora.Plan.POCKET)
	await _until(func(): return kik._step == Kikimora.Step.WORK, 3.0, "вышла на тропу")
	await _wait(0.45)
	await _shot("1_runs")
	await _until(func(): return kik.loot >= 3, 4.0, "тянет из кармана по одной")
	_expect(hero.dazed_left > 0.0, "герой в ступоре")
	await _shot("1_robs")
	await _until(func(): return hero.dazed_left <= 0.0, 2.0, "пришёл в себя")
	_expect(hud.gold_count == gold - kik.loot, "в кошельке стало меньше: %d" % hud.gold_count)
	await _wait(0.35)
	await _shot("2_flees")
	var way := signf(kik.global_position.x - hero.global_position.x)
	Input.action_press("run")
	Input.action_press("right" if way > 0.0 else "left")
	await _until(func(): return absf(kik.global_position.x - hero.global_position.x) < 30.0, 6.0, "с добычей её можно догнать")
	Input.action_release("right")
	Input.action_release("left")
	Input.action_release("run")
	await _strike("догнал и ударил")
	_expect(kik.loot == 0, "всё высыпалось")
	await _wait(0.12)
	await _shot("3_spills")
	await _until(func(): return not is_instance_valid(kik), 6.0, "ушла в воду живая")
	gold = hud.gold_count
	hero.state = hero.BLOCK
	Input.action_press("block")
	kik = g.send_kikimora(Kikimora.Plan.POCKET)
	await _until(func(): return kik._step == Kikimora.Step.FLEE, 5.0, "отступила")
	_expect(kik.loot == 0 and hud.gold_count >= gold, "корзина закрывает карман")
	Input.action_release("block")
	await _until(func(): return not is_instance_valid(kik), 5.0, "ушла с пустыми лапами")

func _claws() -> void:
	g.current_day = 5
	g.skip_to_night()
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()
	_expect(Kikimora.Plan.CLAWS in g.kikimora_plans(), "ночью пятого дня дерётся")
	var health: int = hero.health
	kik = g.send_kikimora(Kikimora.Plan.CLAWS)
	await _until(func(): return kik._swing > 0.2, 5.0, "замахнулась")
	await _shot("1_swing")
	await _until(func(): return hero.health < health, 2.0, "попала")
	await _shot("2_strike")
	await _until(func(): return not is_instance_valid(kik), 14.0, "нападалась и ушла")
	kik = g.send_kikimora(Kikimora.Plan.CLAWS)
	await _until(func(): return kik._swing > 0.0, 5.0, "подбежала снова")
	await _strike("палка достаёт её на тропе")
	await _until(func(): return not is_instance_valid(kik), 8.0, "побитая ушла")
	g._kikimora_left = 0.0   # и сама выходит, когда приходит срок
	await _until(func(): return not get_tree().get_nodes_in_group("kikimoras").is_empty(), 2.0, "выходит по часам")
	kik = get_tree().get_first_node_in_group("kikimoras")
	hero._zap(kik, 50.0)
	_expect(kik.hits > 0 and kik.modulate != Color.WHITE, "молния её ранит")

# Бегает к лавке: сгребает всё, уносит, копит; от удара высыпается всё сразу
func _raid() -> void:
	g.current_day = 2
	for coin in get_tree().get_nodes_in_group("loot"): coin.queue_free()
	hero.position.x = -60.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(0.5)
	g._raid_left = 0.0
	await _wait(0.5)
	_expect(get_tree().get_nodes_in_group("kikimoras").is_empty(), "пустая земля её не манит")
	for x in [-260.0, -120.0, 150.0, 300.0]:
		Gold.spawn(g.get_node("Mobs"), Vector2(x, 560.0), 5, 20.0, 60.0)
	await _wait(0.4)
	kik = get_tree().get_first_node_in_group("kikimoras")
	_expect(kik != null and kik.plan == Kikimora.Plan.RAID, "вынырнула за монетами")
	await _until(func(): return kik.loot >= 5, 5.0, "начала собирать")
	await _shot("1_near")
	await _until(func(): return kik.loot >= 14, 5.0, "собирает у лавки")
	await _shot("2_shop")
	_expect(g.own_goal().begins_with("Кикимора крадёт"), "цель вверху")
	await _until(func(): return kik._step == Kikimora.Step.FLEE, 8.0, "собрала и бежит")
	_expect(kik.loot == 20 and _coins_near() == 0, "собрала всё: %d, осталось %d" % [kik.loot, _coins_near()])
	await _wait(0.4)
	await _shot("3_flees")
	var cfg := ConfigFile.new()
	g.save_own(cfg)
	_expect(cfg.get_value("swamp", "hoard") == 20, "сохранение помнит и то, что в лапах")
	await _until(func(): return not is_instance_valid(kik), 12.0, "ушла в воду")
	_expect(g.hoard == 20, "унесённое не пропало: %d" % g.hoard)
	await _wait(0.2)
	await _shot("4_hint")
	g.hoard = 60
	g._raid_left = 0.0
	Gold.spawn(g.get_node("Mobs"), Vector2(200.0, 560.0), 1, 20.0, 60.0)
	await _until(func(): return not get_tree().get_nodes_in_group("kikimoras").is_empty(), 2.0, "вернулась и за одной")
	kik = get_tree().get_first_node_in_group("kikimoras")
	_expect(kik.loot == 60 and g.hoard == 0, "всё старое при ней")
	hero.position.x = 260.0
	await _until(func(): return absf(kik.global_position.x - hero.global_position.x) < 60.0, 5.0, "подбежала")
	await _strike("ударил")
	await _wait(0.25)
	await _shot("5_spills")
	var worth := 0
	for coin in get_tree().get_nodes_in_group("loot"):
		if coin is Gold and not coin._gone: worth += coin.value
	_expect(kik.loot == 0 and worth + g.get_node("UI/HUD").gold_count - 40 >= 62, "высыпалось всё: на земле %d" % worth)
	await _until(func(): return not is_instance_valid(kik), 8.0, "пустая ушла в воду")
	_expect(g.hoard == 0, "и ничего не унесла")

# Настоящий удар: клавишей, лицом к ней
func _strike(what: String) -> void:
	var hits: int = kik.hits
	hero.anim.flip_h = kik.global_position.x < hero.global_position.x
	hero.flip_atack_collision.rotation_degrees = 180 if hero.anim.flip_h else 0
	Input.action_press("atack")
	await _until(func(): return not is_instance_valid(kik) or kik.hits > hits, 1.2, what)
	Input.action_release("atack")

func _coins_near() -> int:
	return get_tree().get_nodes_in_group("loot").filter(func(c): return c is Gold and not c._gone).size()

func _until(done: Callable, limit: float, what: String) -> void:
	var left := limit
	while left > 0.0 and not done.call():
		await get_tree().process_frame
		left -= get_process_delta_time()
	_expect(left > 0.0, what)

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
