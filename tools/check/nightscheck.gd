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
	Places.now = 1
	tree.change_scene_to_file("res://swamp.tscn")
	await _wait(1.5)
	g = tree.current_scene
	Tuning.immortal = true
	Tuning.strong_shop = true
	g.current_day = 4
	if tag == "days": await _days()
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
	var fern: FernFlower = g.odd.night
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
	g.odd.begin(OddNights.Kind.FERN)
	fern = g.odd.night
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
	g.odd._bag = [OddNights.Kind.FERN]
	g.state = g.EVENING
	g.timer.start(32.0)
	_stand(-150.0)
	await _wait(0.3)
	_expect(g.odd.kind == OddNights.Kind.FERN, "цветок ждёт ещё днём")
	var fern: FernFlower = g.odd.night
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

func _days() -> void:
	var odd: OddNights = g.odd
	var seen := []
	for day in range(1, 12):
		g.current_day = day
		g._siege_night = 0
		g.state = g.NIGHT
		await _wait(0.12)
		if odd.kind != OddNights.Kind.NONE:
			seen.append([day, odd.kind])
			if seen.size() == 1:
				var cfg := ConfigFile.new()
				odd.save(cfg)
				var again := OddNights.new()
				again.game = g
				again.restore(cfg)
				_expect(again._next_day == day and again._draw_lot() == odd.kind, "после загрузки ночь та же")
				again.free()
		g.state = g.DAY
		await _wait(0.12)
		_expect(odd.kind == OddNights.Kind.NONE, "утром ночь кончилась")
	print("ночи: ", seen)
	_expect(seen.map(func(n): return n[0]) == [4, 7, 10], "дни 4, 7, 10")
	var kinds := seen.map(func(n): return n[1])
	kinds.sort()
	_expect(kinds == [1, 2, 3], "каждая по разу")
	# намёк лавочника
	g.current_day = 13
	g.state = g.NIGHT
	_stand(-200.0)
	await _wait(3.6)
	_expect(g._siege_text.text.begins_with("Лавочник"), "лавочник намекнул")
	_expect(odd.kind == OddNights.Kind.FERN, "не сорвал — папоротник снова первый")
	await _shot("1_hint")
	_expect(g.get_node("Manager")._save_game(), "сохраняется")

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
