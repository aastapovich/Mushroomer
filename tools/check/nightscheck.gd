extends Node
# Особенные ночи второго уровня: цветёт папоротник, гроза, туман; когда приходят и что сохраняется

var out := ""
var tag := ""
var bad := 0
var g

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
	Global.intro_seen = true
	if tag != "forest": Places.now = 1
	tree.change_scene_to_file("res://game.tscn" if tag == "forest" else "res://swamp.tscn")
	await _wait(1.5)
	g = tree.current_scene
	Tuning.immortal = true
	Tuning.strong_shop = true
	g.current_day = 4
	if tag == "days": await _days()
	elif tag.begins_with("weather"): await _weather()
	elif tag == "forest": await _forest()
	elif tag == "fernrun": await _fernrun()
	elif tag.begins_with("fern"): await _fern()
	elif tag.begins_with("storm"): await _storm()
	else: await _fog()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

func _stand(x: float) -> void:
	Signals.player.position.x = x
	Signals.player.get_node("Camera2D").reset_smoothing()

func _fern() -> void:
	_stand(-200.0)
	g.odd.try_now(OddNights.Kind.FERN)
	var fern: FernFlower = g.odd.fern
	var hud = g.get_node("UI/HUD")
	print("цветок в ", fern.position.x)
	_stand(fern.position.x + 520.0)
	await _wait(2.2)
	await _shot("1_bud")
	_stand(-200.0)
	await _wait(4.6)
	_expect(fern.state == FernFlower.OPEN, "цветок раскрылся")
	_expect(g.own_goal().begins_with("Огненный"), "строка вверху говорит о цветке")
	await _shot("2_far")
	_stand(fern.position.x + 1000.0)
	await _wait(0.5)
	await _shot("3_nearer")
	_stand(fern.position.x + 420.0)
	await _wait(2.4)
	await _shot("4_flower")
	_expect(get_tree().get_nodes_in_group("hunters").is_empty(), "сторожа ещё спят")
	_stand(fern.position.x + 330.0)
	await _wait(1.7)
	await _shot("5_guards")
	_expect(get_tree().get_nodes_in_group("hunters").size() == 4, "встали четыре сторожа")
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()
	var gold: int = hud.gold_count
	var red: int = hud.red_count
	_stand(fern.position.x + 20.0)
	await _wait(0.7)
	await _shot("6_pick")
	for i in 5:
		await _wait(0.55)
		await _shot("7_treasure%d" % i)
	_expect(fern.state == FernFlower.PICKED, "цветок сорван")
	Signals.player.magnet_left = 10.0
	await _wait(5.0)
	_expect(hud.gold_count - gold >= Balance.FERN_GOLD * 0.8, "золото из клада: %d" % (hud.gold_count - gold))
	_expect(hud.red_count - red == Balance.FERN_RED, "красные алмазы: %d" % (hud.red_count - red))
	await _shot("8_after")
	# не успел
	g.odd.grow_fern()
	fern = g.odd.fern
	fern.opens_in = 0.1
	_stand(fern.position.x + 500.0)
	await _wait(1.0)
	fern.left = 0.0
	await _wait(0.8)
	await _shot("9_wilt")
	_expect(fern.state == FernFlower.GONE, "цветок погас")
	await _wait(1.5)
	_expect(fern.heat == 0.0 and g.own_goal() == "", "и света от него нет")

func _storm() -> void:
	_stand(-900.0)
	g.odd.try_now(OddNights.Kind.STORM)
	var storm: StormNight = g.odd.night
	storm.next_in = 100.0
	await _wait(3.6)
	_expect(Sounds._self._ambient_name == "Дождь" and Sounds._self._ambient.playing, "слышен дождь")
	await _shot("1_rain")
	storm.far_flash()
	await _wait(0.12)
	await _shot("2_far_flash")
	await _wait(1.0)
	var bones = g._spawn_from_edge(40)
	bones.position.x = -1150.0
	await _wait(0.6)
	storm.aim(-1130.0)
	await _wait(0.35)
	await _shot("3_mark_a")
	await _wait(0.5)
	await _shot("3_mark")
	while not storm._marks.is_empty():
		await get_tree().process_frame
	for i in 8:
		await _shot("4_bolt%d" % i)
		await _wait(0.03)
	_expect(not is_instance_valid(bones) or not bones.alive, "скелет под молнией рассыпался")
	await _wait(0.8)
	for mob in get_tree().get_nodes_in_group("skeletons") + get_tree().get_nodes_in_group("mushrooms"): mob.queue_free()
	await _wait(0.1)
	for n in 3:
		var hurt: int = Signals.player.health
		Tuning.immortal = n != 0
		storm.aim(Signals.player.global_position.x + (30.0 if n == 0 else 260.0 * (n * 2 - 3)))
		while not storm._marks.is_empty():
			await get_tree().process_frame
		await _wait(0.06)
		await _shot("5_strike%d" % n)
		if n == 0: _expect(Signals.player.health == hurt - Balance.STORM_HERO, "герою досталось: %d → %d" % [hurt, Signals.player.health])
		await _wait(0.9)
	_stand(1500.0)
	await _wait(0.8)
	storm.aim(1700.0)
	while not storm._marks.is_empty():
		await get_tree().process_frame
	await _wait(0.06)
	await _shot("6_swamp")
	for i in 300:
		var x := storm._target()
		if absf(x - Signals.shop.global_position.x) < StormNight.SHOP_SAFE - 1.0:
			_expect(false, "лавку не трогает")
			break
	storm.next_in = 0.0
	await _wait(0.3)
	_expect(storm._marks.size() == 1, "молнии бьют сами")
	g.odd.finish()
	storm.power = 0.1
	await _wait(1.6)
	_expect(not is_instance_valid(storm) and g.get_node("BG/MoonLayer").modulate.a == 1.0, "гроза ушла, луна вернулась")

func _fog() -> void:
	_stand(-160.0)
	g.odd.try_now(OddNights.Kind.FOG)
	var fog: NightFog = g.odd.night
	var full: int = maxi(roundi((g.skeleton_wave_count + roundi((Levels.growth_day(4) - 1.0) * g.skeleton_wave_growth)) * Global.difficulty * Balance.difficulty("wave") * Balance.FOG_WAVE), 1)
	_expect(g._siege_remaining == full and g.wave_share == 1.0, "скелетов меньше: %d" % g._siege_remaining)
	for i in 6:
		var bones = g._spawn_from_edge(60)
		bones.position.x = [-420.0, -640.0, -790.0, 500.0, 690.0, -1500.0][i]
	await _wait(4.6)
	_expect(fog.power == 1.0, "туман сгустился")
	await _shot("1_shop")
	_stand(-1300.0)
	await _wait(1.0)
	await _shot("2_forest")
	_stand(1500.0)
	await _wait(0.8)
	await _shot("3_swamp")
	_stand(-560.0)
	await _wait(0.8)
	await _shot("4_edge")
	_expect(fog.hides(Vector2(-900, 600)) > 0.9 and fog.hides(Vector2(-100, 600)) < 0.4, "вдали густо, у лавки реже")
	_expect(fog._milk.size.y < 300.0 and fog._puffs.size.y < 200.0 and fog._clouds.size.y < 400.0, "окна не во весь экран")
	g.odd.finish()
	fog.power = 0.1
	await _wait(1.2)
	_expect(not is_instance_valid(fog), "туман рассеялся")

# Настоящий забег: день, герой у лавки. Вспыхнуло — бежит, срывает, собирает клад и бежит обратно
func _fernrun() -> void:
	Tuning.immortal = true
	var hero = Signals.player
	var hud = g.get_node("UI/HUD")
	g._wanderers.paused = true
	g.current_day = 4
	g.day_count = 5
	g.odd._next_fern = 4
	g.state = g.EVENING
	g.timer.start(32.0)
	_stand(-150.0)
	await _wait(0.3)
	_expect(is_instance_valid(g.odd.fern), "цветок ждёт ещё днём")
	var fern: FernFlower = g.odd.fern
	fern.position.x = FernFlower.FROM      # самое дальнее место
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()   # здесь меряем дорогу, а не драку
	var shroom = g.get_node("Mobs/Mushroom1")
	await _until(func(): return fern.state == FernFlower.OPEN, 30.0)
	print("  вспыхнул за %.1f с до волны, гореть ещё %.1f с" % [g.siege_in(), fern.left])
	await _shot("1_far")
	var gold: int = hud.gold_count
	Input.action_press("run")
	Input.action_press("left")
	get_tree().create_timer(2.0).timeout.connect(_shot.bind("1_glow"))
	var next := [0]
	await _until(func():
		if Time.get_ticks_msec() > next[0]:
			next[0] = Time.get_ticks_msec() + 1000
			print("    x %.0f, состояние %d, скорость %.0f, яд %.1f, оглушён %.1f, держат %.1f" % [hero.position.x, hero.state, hero.velocity.x, hero.poison_left, hero.dazed_left, hero.held_left])
		return hero.position.x < fern.position.x + 25.0, 30.0)
	print("  добежал: до волны %.1f с, гореть %.1f с" % [g.siege_in(), fern.left])
	Input.action_release("left")
	Input.action_release("run")
	await _shot("2_there")
	_expect(not shroom.visible, "гриб у лавки спрятался")
	await _until(func():
		var foes := get_tree().get_nodes_in_group("hunters").filter(func(mob): return mob.alive and absf(mob.position.x - hero.position.x) < 95.0)
		if foes and hero.state == hero.MOVE:      # отбивается, чтобы дали сорвать
			hero.anim.flip_h = foes[0].position.x < hero.position.x
			hero.flip_atack_collision.rotation_degrees = 180 if hero.anim.flip_h else 0
			hero.state = hero.ATTACK
		return fern.state != FernFlower.OPEN, 20.0)
	_expect(fern.state == FernFlower.PICKED, "успел сорвать")
	print("  сорвал: до волны %.1f с" % g.siege_in())
	await _shot("3_picked")
	hero.magnet_left = 6.0
	await _until(func(): return hud.gold_count - gold >= Balance.FERN_GOLD * 0.8, 9.0)
	print("  собрал %d: до волны %.1f с, вышла: %s" % [hud.gold_count - gold, g.siege_in(), g._siege_coming])
	_expect(hud.gold_count - gold >= Balance.FERN_GOLD * 0.8 and (g.siege_in() < 5.0 or g._siege_coming), "клад собран прямо к выходу волны")
	await _shot("4_loot")
	Input.action_press("run")
	Input.action_press("right")
	await _until(func(): return hero.position.x > -300.0, 30.0)
	Input.action_release("right")
	Input.action_release("run")
	var near: float = get_tree().get_nodes_in_group("skeletons").reduce(func(least, mob): return minf(least, absf(mob.position.x)) if mob.from_ground else least, 9999.0)
	print("  вернулся, до волны: ближний скелет в %.0f от лавки, лавка %d" % [near, Signals.shop.health])
	await _until(func(): return shroom.visible, 20.0)
	await _wait(1.5)
	_expect(shroom.visible and shroom.state != shroom.State.HIDE and shroom.rig.position.y == 0.0, "гриб снова вырос")
	_expect(near > 700.0 and Signals.shop.health == Signals.shop.max_value_health, "успел раньше скелетов")

func _until(ready: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not ready.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame

# Дождь вечером и туман утром: только вид. Туман к полудню расходится
func _weather() -> void:
	var odd: OddNights = g.odd
	for mob in get_tree().get_nodes_in_group("mushrooms"): mob.queue_free()
	g.current_day = 2
	g._siege_night = 0
	g.state = g.NIGHT
	g.timer.start(40.0)
	g.evening_state()
	_stand(-700.0)
	await _wait(0.2)
	_expect(is_instance_valid(odd.rain) and odd.rain.mild and odd.kind == OddNights.Kind.NONE, "вечером второго дня дождь")
	var rain: StormNight = odd.rain
	rain.come = 2.0
	rain.next_in = 0.0
	await _wait(3.5)
	_expect(rain._marks.is_empty(), "в землю не бьёт")
	_expect(g.night_voice() == "Дождь", "слышен дождь")
	await _shot("1_evening_rain")
	g.set_night(true, 0.1)
	await _wait(0.4)
	await _shot("2_night_rain")
	rain.far_flash()
	await _wait(0.12)
	await _shot("3_night_flash")
	# рассвет третьего дня: дождь кончился, пришёл туман
	g._siege_remaining = 0
	g._siege_to_spawn = 0
	g.timer_spavn.stop()
	for mob in get_tree().get_nodes_in_group("skeletons"): mob.queue_free()
	g.day_count = 3
	g.state = g.MORNING
	g._on_day_night_timeout()
	await _wait(0.3)
	_expect(not is_instance_valid(odd.rain) and is_instance_valid(odd.mist), "утром дождя нет, туман есть")
	var mist: NightFog = odd.mist
	mist.come = 2.0
	_stand(-160.0)
	g.set_night(false, 0.5)
	await _wait(3.0)
	await _shot("4_mist_shop")
	_stand(-1300.0)
	await _wait(0.8)
	await _shot("5_mist_forest")
	_stand(1500.0)
	await _wait(0.8)
	await _shot("6_mist_swamp")
	_expect(odd.wave() == 1.0, "скелетов туман не убавляет")
	odd._mist_left = 0.0
	mist.goes = 5.0
	await _wait(2.2)
	await _shot("7_mist_goes")
	await _wait(3.4)
	_expect(not is_instance_valid(mist), "к полудню разошёлся")

# Первый уровень: дождь днём третьего дня и ночью пятого
func _forest() -> void:
	var showers: ForestRain = g.showers
	g.timer.stop()
	g.timer_spavn.stop()
	var seen := []
	for day in range(1, 8):
		g.current_day = day
		for when in ["day", "night"]:
			g._siege_night = day if when == "night" else 0
			g._siege_coming = false
			g.state = g.EVENING if when == "day" else g.MORNING
			await _wait(0.06)
			for page in g.get_children().filter(func(node): return node is StoryScreen): page.queue_free()   # история ставит паузу
			get_tree().paused = false
			await _wait(0.06)
			if not is_instance_valid(showers.rain):
				continue
			seen.append([day, when])
			showers.rain.come = 1.5
			g.set_night(when == "night", 0.1)
			_stand(-500.0)
			await _wait(2.6)
			_expect(g.night_voice() == "Дождь" and showers.rain._marks.is_empty(), "слышно, и в землю не бьёт")
			await _shot("1_" + when)
			showers.rain.far_flash()
			await _wait(0.12)
			await _shot("2_%s_flash" % when)
			showers._left = 0.0
			await _wait(0.1)
			_expect(not is_instance_valid(showers.rain), "кончился")
	_expect(seen == [[3, "day"], [5, "night"]], "по одному разу: %s" % [seen])

func _days() -> void:
	var odd: OddNights = g.odd
	var log := {"цветок": [], "выручил": [], "ночь": [], "дождь": [], "туман": []}
	for poor in [false, true]:
		for key in log: log[key] = []
		for pair in [["_next_day", 4], ["_next_fern", 3], ["_fern_day", -9], ["_asked", 0], ["_wet_day", -9], ["_sky_day", 0], ["_mist_day", 0], ["_bag", []]]:
			odd.set(pair[0], pair[1])
		g.set_upgrades({"sword": 1 if poor else 5, "basket": 1 if poor else 5, "walls": 1 if poor else 5, "vitality": 1 if poor else 5, "reach": 1 if poor else 5, "slide": 1 if poor else 5})
		Signals.shop.health = Signals.shop.max_value_health
		Signals.player.lives = 3
		for day in range(1, 15):
			g.current_day = day
			g._siege_night = 0
			g.state = g.DAY
			await _wait(0.06)
			_expect(odd.kind == OddNights.Kind.NONE and not is_instance_valid(odd.fern), "утром всё кончилось")
			if is_instance_valid(odd.mist):
				log["туман"].append(day)
				odd._mist_left = 0.0
			g.state = g.EVENING
			g.timer.start(38.0)
			var planned: int = odd._next_fern
			await _wait(0.06)
			if is_instance_valid(odd.fern):
				log["цветок" if day >= planned else "выручил"].append(day)
				var again := _reload(odd)
				_expect(again._next_fern == day, "после загрузки цветок тот же")
				again.free()
			g.state = g.NIGHT
			await _wait(0.06)
			if odd.kind != OddNights.Kind.NONE:
				log["ночь"].append([day, odd.kind])
				var again := _reload(odd)
				_expect(again._next_day == day and again._draw_lot() == odd.kind, "после загрузки ночь та же")
				again.free()
			if is_instance_valid(odd.rain):
				log["дождь"].append(day)
		print("  туго" if poor else "  богат", ": ", log)
		var first: Array = log["цветок"].filter(func(day): return day <= 10)
		_expect(first.size() in [2, 3], "цветок по очереди 2–3 раза за десять дней: %s" % [first])
		_expect(log["выручил"].is_empty() != poor, "выручает только того, кому туго")
		var all: Array = log["цветок"] + log["выручил"]
		all.sort()
		_expect(range(1, all.size()).all(func(i): return all[i] - all[i - 1] >= 2), "но не два дня подряд: %s" % [all])
		_expect(log["ночь"].map(func(n): return n[0]) == [4, 7, 10, 13], "особенные ночи 4, 7, 10, 13")
		_expect(log["дождь"].size() >= 3 and log["туман"].size() >= 4, "дождь и туман бывают часто")
	# полив: деньги взяты, назавтра цветёт, не успел — пропало
	var hud = g.get_node("UI/HUD")
	g.set_upgrades({"sword": 5, "basket": 5, "walls": 5, "vitality": 5, "reach": 5, "slide": 5})
	Signals.shop.health = Signals.shop.max_value_health
	odd._next_fern = 99
	odd._fern_day = 14
	g.boss_state = g.Boss.DEFEATED          # чтобы были видны все строки лавки
	hud.load_state({"gold": 50, "diamond": 0, "killed": 0, "bones_bank": 200, "skill": 0, "red": 0})
	var shop := TradeScreen.new()
	shop.game = g
	shop.hud = hud
	g.add_child(shop)
	shop.show_tab("shop", "water")
	await _wait(0.4)
	await _shot("2_water")
	var bones: int = hud.balance("bones")
	get_tree().paused = true               # как в игре
	shop.buy("water")
	shop.buy("water")
	await _wait(0.2)
	await _shot("3_watered")
	_expect(bones - hud.balance("bones") == Balance.WATER_BONES and odd.watered and odd.waterings == 1, "полили один раз за %d" % (bones - hud.balance("bones")))
	get_tree().paused = false
	shop.close()
	g.boss_state = g.Boss.SLEEPING
	g.current_day = 15
	g.state = g.DAY
	await _wait(0.06)
	g.state = g.EVENING
	g.timer.start(38.0)
	await _wait(0.06)
	_expect(is_instance_valid(odd.fern) and not odd.watered, "политый зацветёт")
	var back := _reload(odd)
	_expect(back.watered and back._next_fern == 99, "после загрузки снова полит")
	back.free()
	g.current_day = 16
	g.state = g.DAY
	await _wait(0.06)
	_expect(not is_instance_valid(odd.fern) and not odd.watered, "не успел — полив пропал")
	# намёк лавочника
	odd._words.clear()
	odd._asked = 0
	odd._next_fern = 17
	g.current_day = 17
	g.state = g.DAY
	await _wait(0.06)
	g.state = g.EVENING
	g.timer.start(38.0)
	_stand(-200.0)
	await _wait(3.6)
	_expect(g._siege_text.text.begins_with("Лавочник"), "лавочник намекнул")
	await _shot("1_hint")
	_expect(g.get_node("Manager")._save_game(), "сохраняется")

func _reload(odd: OddNights) -> OddNights:
	var cfg := ConfigFile.new()
	odd.save(cfg)
	var again := OddNights.new()
	again.game = g
	again.restore(cfg)
	return again

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)

func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)   # по часам: на загрузке таймеры дерева убегают вперёд
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame

func _shot(what: String) -> void:
	RenderingServer.force_draw()
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
