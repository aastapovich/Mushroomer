extends Node
# Второй уровень: снимки границы, леса, болота, кикиморы и ночи. Вторая половина — ускоренная ночь: доходят ли скелеты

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
	if tag.begins_with("en"): Lang._apply("en")
	else: Lang._apply("ru")
	Global.road_loot = {"gold": 40, "diamond": 2, "red": 1}
	tree.change_scene_to_file("res://swamp.tscn")
	for i in 11:
		await _wait(1.5)
		await _shot("1_intro%d" % i)
	var g = tree.current_scene
	var waited := 0.0
	while g.cutscene and waited < 25.0:
		await _wait(0.5)
		waited += 0.5
	_expect(g.cutscene == null, "сценка закончилась")
	_expect(is_zero_approx(Signals.shop.global_position.x), "лавка на своём месте")
	_expect(tree.get_nodes_in_group("mushrooms").size() == 2, "два гриба в лесу")
	_expect(tree.get_nodes_in_group("mushrooms").all(func(m): return m.gold_coin_count == 9 and m.diamond_coin_count == 2), "гриб щедрее")
	var hud = g.get_node("UI/HUD")
	_expect(hud.balance("gold") >= 40 and hud.balance("diamond") == 2 and hud.balance("red") == 1, "собранное в пути при герое")
	_expect(Signals.shop.visual.level == 1 and g.upgrades.values().all(func(v): return v == 1), "улучшения первой ступени, лавка вторая")
	_expect(Signals.player.lightning_charge() >= 0.0 and not Signals.player.laser_unlocked, "молния есть, лазера ещё нет")
	var guard = g.get_node("Mobs/Mushroom1")
	var sees: float = guard.patrol_range * 0.5 + guard.get_node("Chase/ChasePlayer").shape.size.x * 0.5
	_expect(absf(absf(guard.home_origin) - sees - g.trade_distance) < 25.0, "гриб видит героя до границы лавки: %d" % (absf(guard.home_origin) - sees))
	var mushroom = g.get_node("Mobs/Mushroom2")
	mushroom._respawn()
	_expect(is_equal_approx(mushroom.position.x, g.house_mushroom), "гриб возвращается на своё место")
	Tuning.immortal = true
	await _wait(0.6)
	await _shot("2_forest")
	await _go_to(g, -1500.0, "2_pines")
	await _go_to(g, 120.0, "3_border")
	var voices = g.find_children("*", "SwampVoices", false, false)[0]
	_expect(voices._loud < 0.6, "у лавки лягушек слышно вполсилы: %.2f" % voices._loud)
	await _go_to(g, 1450.0, "4_swamp")
	_expect(voices._frogs.playing and voices._frogs.volume_db > -20.0, "на болоте поют лягушки: %.1f" % voices._frogs.volume_db)
	_expect(Sounds._self._music_name == "Музыка_болото" and Sounds._self._music.playing, "музыка болота")
	voices._bubble_left = 0.0
	await _wait(0.1)
	_expect(_heard("Болото_бульк"), "трясина булькает")
	var gold: int = g.get_node("UI/HUD").gold_count
	Input.action_press("right")
	await _wait(3.5)   # между кучками бывает до 276 точек, шаг — 100 в секунду
	Input.action_release("right")
	_expect(g.get_node("UI/HUD").gold_count > gold, "монеты на тропе собираются")
	g._sky._day_time = 60.0
	g.set_night(false, 0.1)
	await _go_to(g, 200.0, "5_border_day")
	await _go_to(g, 2350.0, "6_swamp_day")
	await _go_to(g, -950.0, "6_stones")
	await _go_to(g, -4300.0, "7_house_side")
	_expect(voices._loud == 0.0, "в глубине леса лягушек не слышно")
	g.skip_to_night()
	_expect(g._siege_remaining > 0, "волна вышла")
	Signals.player.position.x = 300.0
	Engine.time_scale = 5.0
	await _wait(11.0)
	Engine.time_scale = 1.0
	await _wait(0.4)           # стоп-кадр от удара мог вернуть ускорение
	Engine.time_scale = 1.0
	g.owl.next_in = 0.0
	await _wait(0.4)
	_expect(_heard("Филин") or _heard("Сова"), "ночью ухает филин")
	_expect(Sounds._self._music_name == "Музыка_болото_осада" and Sounds._self._music.playing, "музыка осады")
	await _shot("8_night")
	var near := tree.get_nodes_in_group("skeletons").filter(func(s): return absf(s.global_position.x) < 900.0)
	_expect(near.any(func(s): return s.global_position.x < 0.0) and near.any(func(s): return s.global_position.x > 0.0), "скелеты дошли до лавки с обеих сторон")
	_expect(tree.get_nodes_in_group("skeletons").all(func(s): return s.gold_coin_count == 3), "за скелета три монеты")
	_expect(tree.get_nodes_in_group("skeletons").all(func(s): return s.position.y < 700.0), "никто не провалился в воду")
	g.current_day = 3
	g._story_wait = 60.0  # не ждём, пока добьют ночную волну
	await _wait(0.5)
	_expect(g.get_node("House/MonsterHouse").dormant and not g.get_node("House/MonsterHouse2").dormant, "на третий день просыпается терем Короля")
	await _terem(g)
	_expect(g.get_node("Manager")._save_game(), "на болоте можно сохраняться")
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

# Терем: стоит, получает по сердцу, бросает бомбы, рушится, остаются руины
func _terem(g) -> void:
	for mob in get_tree().get_nodes_in_group("skeletons") + get_tree().get_nodes_in_group("mushrooms"): mob.queue_free()
	g._siege_to_spawn = 0
	var house = g.get_node("House/MonsterHouse2")
	house.spawn()
	await _go_to(g, house.position.x + 330.0, "9_terem")
	Signals.player.position.x = house.position.x + house.heart_at.x - 60.0
	Signals.player.anim.flip_h = false
	Signals.player.flip_atack_collision.rotation_degrees = 0
	house.skeleton_timer.stop()
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()  # удар скелета сорвал бы взмах
	await _wait(0.6)
	for i in 4:                      # под нагрузкой один взмах может не успеть
		Input.action_press("atack")
		await _wait(0.7)
		Input.action_release("atack")
		if house.current_health < house.home_hearth: break
		await _wait(0.1)
	_expect(house.current_health < house.home_hearth and house.heart_found, "палка достаёт до сердца в дупле (состояние героя %d, скелетов рядом %d)" % [Signals.player.state, get_tree().get_nodes_in_group("skeletons").filter(func(m): return absf(m.global_position.x - Signals.player.global_position.x) < 200.0).size()])
	await _wait(0.25)
	await _shot("9_terem_heart")
	var bombs := [0]
	g.get_node("House").child_entered_tree.connect(func(n): if "spider_fury" in n and "fuse" in n: bombs[0] += 1)
	house._launch_volley()
	await _wait(0.5)
	_expect(bombs[0] > 0, "из трубы летят бомбы")
	await _shot("9_terem_bomb")
	house.take_damage(99999)
	await _wait(1.1)
	await _shot("9_terem_fall")
	await _wait(4.5)
	_expect(g.get_node_or_null("House/MonsterHouse2") == null, "терема больше нет")
	await _wait(1.5)
	_expect(is_instance_valid(g.king) and g.king is LimpingKing, "вышел хромой Король")
	_expect(get_tree().get_nodes_in_group("house_ruins").size() == 1, "остались руины")
	_expect(Signals.player.laser_unlocked, "лазер получен")
	await _shot("9_terem_ruins")

func _go_to(g, x: float, what: String) -> void:
	Signals.player.position.x = x
	Signals.player.get_node("Camera2D").reset_smoothing()
	await _wait(1.9)
	await _shot(what)

# Звучит ли сейчас звук, чьё имя так начинается
func _heard(sound: String) -> bool:
	return Sounds._self._pool.any(func(p): return p.playing and p.stream.resource_path.get_file().begins_with(sound))

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
