extends Node
# Утренние грибы: экран на разных окнах (look…), что даёт каждый гриб (eat), сытая избушка ночью (kick), сохранение (keep)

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
	Global.level = Levels.EASY
	Places.start(tree, 1)
	Global.intro_seen = true
	await _opened()
	Tuning.immortal = true
	_expect(not g.treat.tray_out(), "в первый день грибов нет")
	g.open_trade()
	var shelf = g.get_children().filter(func(c): return c is TradeScreen)[0]
	shelf.show_tab("hero")
	var early: bool = shelf._buttons["mushrooms"].visible
	shelf.show_tab("shop")
	_expect(not early and not shelf._buttons["feed"].visible and not shelf._buttons["water"].visible, "и в лавке про грибы и полив ещё ни слова")
	shelf.close()
	await _wait(0.2)
	await call("_look" if tag.begins_with("look") else "_" + tag)
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

func _opened() -> void:
	await get_tree().process_frame
	await _wait(1.0)
	g = get_tree().current_scene
	hero = Signals.player
	g._kikimora_left = 1000.0
	g._wanderers.paused = true
	for mob in get_tree().get_nodes_in_group("mushrooms"): mob.queue_free()

# Настоящее утро этого дня, герой у лавки
func _morning(day: int, x: float = 168.0) -> void:
	g._siege_remaining = 0
	g._siege_to_spawn = 0
	g._siege_coming = false
	g.day_count = day
	g.state = g.MORNING
	g._on_day_night_timeout()
	g._sky._day_time = 60.0
	g.set_night(false, 0.1)
	hero.position.x = x
	hero.anim.flip_h = x > 0.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(1.0)

func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
	await _wait(0.25)

func _screen() -> MorningScreen:
	for node in g.get_children():
		if node is MorningScreen: return node
	return null

func _look() -> void:
	await _morning(2)
	_expect(g.treat.tray_out() and g.treat.tray.out, "утром второго дня поднос на прилавке")
	_expect(g.own_goal() == "Лавочник вынес грибы. Подойди и нажми [G]", "есть подсказка: " + g.own_goal())
	await _shot("1_world")
	await _press("trade")
	var trade = g.get_children().filter(func(c): return c is TradeScreen)[0]
	_expect(trade.tab == "hero" and trade._buttons["mushrooms"].has_focus(), "лавка сама показывает грибы")
	await _wait(0.3)
	await _shot("1_trade")
	await _press("ui_accept")
	await _wait(0.8)
	_expect(_screen() != null and get_tree().paused and not is_instance_valid(trade), "из лавки открылся выбор гриба")
	await _press("ui_cancel")
	await _wait(0.7)
	_expect(_screen() == null and not get_tree().paused, "и закрылся")
	await _press("mushrooms")
	await _wait(0.8)
	_expect(_screen() != null and get_tree().paused, "экран открылся, игра на паузе")
	var view := get_viewport().get_visible_rect()
	var box: Rect2 = _screen()._box.get_global_rect()
	_expect(view.encloses(box), "доски помещаются: %s в %s" % [box, view])
	await _shot("2_blue")
	await _press("ui_right")
	await _wait(0.4)
	_expect(_screen()._name.text == "Золотой гриб", "стрелка меняет гриб")
	await _shot("3_gold")
	await _press("ui_cancel")
	await _wait(0.7)
	_expect(_screen() == null and not get_tree().paused and not g.pause_menu.visible and g.get_node("UI").visible, "Esc закрыл только этот экран")
	_expect(g.treat.tray_out(), "поднос ждёт дальше")
	for level in [2, 4, 5]:
		g.set_upgrades({"walls": level})
		await _press("mushrooms")
		await _wait(0.7)
		await _shot("4_shop%d" % level)
		if level < 5:
			await _press("ui_cancel")
			await _wait(0.7)
	await _press("ui_cancel")
	await _wait(0.7)
	await _press("trade")
	trade = g.get_children().filter(func(c): return c is TradeScreen)[0]
	trade.show_tab("shop", "feed")
	g.get_node("UI/HUD").bones_bank_count = 10
	trade._refresh()
	trade.buy("feed")
	_expect(not g.treat.hut_fed and trade._buttons["feed"].dim, "без костей не накормить")
	g.get_node("UI/HUD").bones_bank_count = 500
	trade._refresh()
	await _wait(0.3)
	await _shot("5_feed")
	var price: int = trade._cost("feed")["bones"]
	trade.buy("feed")
	var left: int = g.get_node("UI/HUD").bones_bank_count
	trade.buy("feed")
	_expect(g.treat.hut_fed and left == 500 - price and g.get_node("UI/HUD").bones_bank_count == left, "лавка сыта за %d костей, второй раз не берут" % price)
	_expect(trade._buttons["feed"].right_text == "сыта до утра" and trade._buttons["feed"].dim, "так и написано")
	await _press("trade")
	await _wait(0.5)
	_expect(g.treat.tray_out() and g.treat.eaten == "", "поднос для героя остался")
	await _shot("6_happy")
	await _press("mushrooms")
	await _wait(0.8)
	await _press("ui_accept")
	await _wait(2.0)
	_expect(_screen() == null and g.treat.eaten != "" and g.treat.hut_fed and not g.treat.tray_out(), "и гриб съеден, и лавка сыта")
	await _shot("6_after")
	await _press("trade")
	trade = g.get_children().filter(func(c): return c is TradeScreen)[0]
	trade.show_tab("hero", "mushrooms")
	_expect(trade._buttons["mushrooms"].right_text == "сегодня уже выбран" and trade._buttons["mushrooms"].dim, "второй раз нельзя")
	await _wait(0.3)
	await _shot("7_hero")
	_expect(not trade._buttons["water"].visible and g.odd.fern_known() == false, "цветка ещё не было — полива нет")
	g.boss_state = g.Boss.DEFEATED
	g.odd._fern_day = 1
	trade.show_tab("shop")
	trade._refresh()
	await _wait(0.3)
	await _shot("7_full")
	await _press("trade")

# Каждый гриб: что даёт, что забирает и что к утру проходит
func _eat() -> void:
	var full: int = hero.max_health
	await _morning(2)
	g.treat.open()
	await _wait(0.8)
	await _press("ui_left")
	await _press("ui_accept")
	await _wait(0.5)
	await _shot("1_sulk")
	await _wait(1.5)
	_expect(g.treat.eaten == "red" and hero.max_health == roundi(full * 0.8) and hero.health <= hero.max_health, "красный: здоровья %d из %d" % [hero.max_health, full])
	_expect(absf(hero.stick_power - 1.33) < 0.01, "палка сильнее")
	await _shot("2_red_hud")
	g.set_upgrades({"vitality": 2})
	_expect(hero.max_health == roundi((g._base_hero_health + Balance.gain("vitality", 2)) * 0.8), "покупка здоровья гриб не отменяет")
	g.set_upgrades({"vitality": 1})
	await _morning(3)
	_expect(g.treat.eaten == "" and hero.max_health == full and hero.stick_power == 1.0 and not g.get_node("UI/HUD")._mushroom.visible, "к утру прошло")
	_expect(g.treat.tray_out(), "и снова поднос")
	var plain := await _run()
	g.treat.take("blue")
	var slow := await _run()
	_expect(absf(slow / plain - 0.9) < 0.04, "синий: ноги тяжелее, %.0f вместо %.0f" % [slow, plain])
	hero.lightning_left = hero.lightning_cooldown * hero.lightning_rest
	await _wait(1.0)
	_expect(hero.lightning_charge() > 0.17, "молния заряжается вдвое быстрее: %.2f за секунду" % hero.lightning_charge())
	await _shot("3_blue_hud")
	await _morning(4)
	_expect(hero.pace == 1.0 and hero.lightning_rest == 1.0, "синий прошёл")
	g.start_siege()
	var usual: int = g._siege_remaining
	_expect(not g.treat.tray_out(), "скелеты вышли — поднос убран")
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()
	await _morning(4)
	g.treat.take("gold")
	g.start_siege()
	_expect(g._siege_remaining == roundi(usual * 1.33) or g._siege_remaining > usual, "золотой: скелетов %d вместо %d" % [g._siege_remaining, usual])
	for coin in get_tree().get_nodes_in_group("loot"): coin.free()
	hero.position.x = -1200.0
	g._spawn_from_edge(0)
	var mob = get_tree().get_nodes_in_group("skeletons").back()
	mob.position.x = 900.0
	await _wait(0.2)
	var price: int = mob.gold_coin_count
	mob.take_damage(9999)
	await _until(func(): return get_tree().get_nodes_in_group("loot").any(func(n): return n is Gold), 4.0, "монеты высыпались")
	await _wait(0.1)
	var coins := get_tree().get_nodes_in_group("loot").filter(func(n): return n is Gold and absf(n.position.x - 900.0) < 300.0).size()
	_expect(coins == price * 2, "золотой: монет %d вместо %d" % [coins, price])
	await _shot("4_gold_hud")

func _run() -> float:
	hero.position.x = -900.0
	Input.action_press("left")
	await _wait(0.5)
	var from: float = hero.position.x
	var start := Time.get_ticks_usec()
	await _wait(1.2)
	var speed: float = absf(hero.position.x - from) / ((Time.get_ticks_usec() - start) / 1e6)
	Input.action_release("left")
	await _wait(0.2)
	return speed

# Голодную лавку бьют днём: терпит одного, от толпы встаёт, отбивается, садится и отдыхает
func _angry() -> void:
	await _morning(2)
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()
	hero.position.x = -900.0
	var kicks: HutKick = g.treat.kicks
	Signals.shop.health = 150
	await _wait(0.3)
	_expect(kicks.angry_left <= 0.0 and not kicks.up, "просто мало здоровья — не сердится")
	Signals.shop.health = Signals.shop.max_value_health
	Balance.HUT_ANGRY = 9
	var walls: int = g.upgrades["walls"]
	g.set_upgrades({"walls": 0})
	var weak := kicks.power()
	g.set_upgrades({"walls": 3})
	_expect(weak == Balance.HUT_KICK and kicks.power() == weak + 15, "пинок растёт со стенами: %d → %d" % [weak, kicks.power()])
	g.set_upgrades({"walls": walls})
	var mobs := []
	for i in 6:
		var mob = g._spawn_from_edge(400)
		mob.position.x = (300.0 + 45.0 * i) * (1.0 if i % 2 else -1.0)
		mobs.append(mob)
	var landed := [0]
	Signals.shop.legs.kicked.connect(func(_s, _a):
		landed[0] += 1
		if landed[0] <= 2: _shot("5_angry%d" % landed[0]))
	hero.position.x = -700.0
	await _until(func(): return kicks.up, 25.0, "рассердилась и встала")
	print("  лавка: %d из %d" % [Signals.shop.health, Signals.shop.max_value_health])
	await _until(func(): return kicks.angry_left <= 0.0, 12.0, "остыла")
	await _wait(1.0)
	_expect(landed[0] >= 2 and mobs.any(func(m): return is_instance_valid(m) and m.health < m._full_health), "пнула %d раз, и больно" % landed[0])
	_expect(not kicks.up and Signals.shop.legs.lift < 1.0, "села")
	var hurt: int = Signals.shop.health
	await _wait(6.0)
	_expect(Signals.shop.health < hurt and not kicks.up and kicks.tired_left > 40.0, "отдыхает, хоть и бьют: %d → %d" % [hurt, Signals.shop.health])

# Сытая избушка: ночью встаёт, пинает скелетов, торгует, упирается перед Ягой, утром садится
func _kick() -> void:
	await _morning(2)
	g.treat.feed_hut()
	await _wait(0.5)
	_expect(not g.treat.kicks.up and Signals.shop.legs.lift < 1.0, "днём стоит на земле")
	g.skip_to_night()
	g._siege_to_spawn = 0
	g.timer_spavn.stop()
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()
	hero.position.x = -20.0
	await _wait(2.4)
	_expect(g.treat.kicks.up and absf(Signals.shop.legs.lift - HutKick.LIFT) < 6.0, "ночью встала на ножки")
	_expect(g.shop_open() and g._near_shop, "и торгует")
	await _shot("1_stands")
	var mobs := []
	for side in [-1.0, 1.0]:
		var mob = g._spawn_from_edge(60)
		mob.position.x = side * 330.0
		mobs.append(mob)
	var kicks := [0]
	Signals.shop.legs.kicked.connect(func(_s, _a):
		kicks[0] += 1
		if kicks[0] <= 2:
			_shot("2_kick%d" % kicks[0]))
	var health: int = mobs[0].health
	var far := [0.0]
	var end := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end and (kicks[0] < 2 or mobs.any(func(m): return is_instance_valid(m) and m._knock != 0.0)):
		await get_tree().process_frame
		for mob in mobs:
			if is_instance_valid(mob) and mob._knock != 0.0: far[0] = maxf(far[0], absf(mob.position.x))
	_expect(kicks[0] >= 2 and far[0] > 330.0, "пнула %d раз, отлетел до %.0f" % [kicks[0], far[0]])
	_expect(mobs.any(func(m): return not is_instance_valid(m) or m.health < health), "и больно")
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()
	# Яга: сытая идёт медленнее голодной
	g._siege_remaining = 0
	await _morning(3, -900.0)
	await _wait(1.0)
	_expect(not g.treat.kicks.up and Signals.shop.legs.lift < 1.0, "утром села")
	_expect(not g.treat.hut_fed, "и снова голодна")
	var ways := []
	for fed in [false, true]:
		g.hut.fed = fed
		var bait := Node2D.new()
		bait.position.x = 1600.0
		g.add_child(bait)
		g.hut.call_to(bait)
		hero.position.x = 60.0   # чтобы попала в кадр
		await _wait(6.0)
		ways.append(Signals.shop.global_position.x)
		if fed: await _shot("3_balk")
		g.hut.release()
		await _until(func(): return not g.hut.away(), 9.0, "вернулась домой")
		bait.queue_free()
	_expect(ways[1] < ways[0] * 0.7, "сытая прошла к Яге %.0f, голодная %.0f" % [ways[1], ways[0]])

func _keep() -> void:
	await _morning(2)
	g.treat.take("red")
	await _wait(0.3)
	hero.health = 50
	_expect(g.get_node("Manager")._save_game(), "сохранили")
	await _load("user://swamp_savegame.cfg")
	_expect(g.treat.eaten == "red" and hero.max_health == 96 or hero.stick_power > 1.3, "гриб действует и после загрузки (%d)" % hero.max_health)
	_expect(not g.treat.tray_out() and g.get_node("UI/HUD")._mushroom.visible, "второй раз сегодня не дают")
	await _morning(3)
	await _load(newest())
	_expect(g.current_day == 3 and g.treat.eaten == "" and hero.stick_power == 1.0, "утреннее сохранение: вчерашний гриб прошёл")
	_expect(g.treat.tray_out(), "поднос вынесли")
	await _shot("1_loaded")
	g.treat.take("gold")
	g.treat.feed_hut()
	g.get_node("Manager")._save_game()
	await _load("user://swamp_savegame.cfg")
	_expect(g.treat.hut_fed and g.hut.fed and g.treat.eaten == "gold" and Gold.plenty == 2, "и гриб, и сытая лавка после загрузки")
	_expect(not g.treat.kicks.up, "но до ночи не встаёт")
	g.treat.take("gold")
	Places.start(get_tree(), 0)
	await get_tree().process_frame
	await _wait(1.0)
	_expect(Gold.plenty == 1, "на первом уровне монет обычно")

# Самое свежее утреннее сохранение
func newest() -> String:
	var found := ""
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("swamp_autosave_"):
			var cfg := ConfigFile.new()
			cfg.load("user://" + file)
			if cfg.get_value("world", "day", 0) == g.current_day: found = "user://" + file
	return found

func _load(path: String) -> void:
	Places.now = -1
	Saves.start(get_tree(), path)
	await _opened()

func _until(ok: Callable, seconds: float, what: String) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not ok.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	_expect(ok.call(), what)

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print(("ok   " if ok else "FAIL ") + what)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()   # окно могли закрыть другие: кадра само оно не дождётся
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
