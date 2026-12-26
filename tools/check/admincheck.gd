extends Node
# Админская панель: -- out=папка name=имя. Проверяет пределы, два файла, числа в идущей игре и вкладку «Проверка»

var opt := {}
var bad := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()

func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	Lang._apply("ru")
	_numbers()
	_files()
	await _secret()
	await _live()
	await _tests()
	await _swamp_test()
	await _back_to_normal()
	print("DONE %s bad=%d" % [opt.name, bad])
	tree.quit()

func _is(what: String, got, want) -> void:
	if got is float or want is float:
		if is_equal_approx(got, want): return
	elif got == want:
		return
	bad += 1
	print("FAIL %s: %s, а надо %s" % [what, got, want])

# Ждёт саму сцену, а не время: первый кадр новой сборки бывает долгим
func _open(scene: String, seconds: float = 1.0) -> Node:
	var tree := get_tree()
	if scene != "": tree.change_scene_to_file(scene)
	await tree.process_frame
	while tree.current_scene == null or not tree.current_scene.is_node_ready(): await tree.process_frame
	for i in 5: await tree.process_frame
	await _wait(seconds)
	return tree.current_scene

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

# Без окна (--headless) проверяет всё то же, только без снимков
func _shot(what: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await get_tree().process_frame
	RenderingServer.force_draw(false)  # закрытое другими окно Mac сам не рисует, и ждать кадра можно вечно
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [opt.out, opt.name, what])

# ── без игры ──
func _numbers() -> void:
	for id in Tuning.ids():
		var ends := Tuning.limits(id)
		var code = Tuning.code(id)
		for n in (code if code is Array else [code]):
			if n < ends[0] or n > ends[1]: _is("%s в своих пределах %s" % [id, ends], n, "внутри")
		_is(id + " читается обратно", Tuning.check(id, Tuning.write(code)).get("value"), code)
	var shown := []
	for row in Tuning.TABLE: shown.append_array(row.slice(1).filter(func(x): return x != ""))
	for row in Tuning.MORE: shown.append(row[1])
	for page in Tuning.PAGES: shown.append_array(Tuning.PAGES[page][1].map(func(x): return x[1]))
	for id in Tuning.ids().filter(func(x): return x.begins_with("up.") or x.begins_with("sound.") or x.begins_with("pick.")): shown.append(id)
	shown.sort()
	var all := Tuning.ids()
	all.sort()
	_is("все числа есть в таблице", shown, all)
	for text in ["", "0", "39", "10000", "abc", "80, 90", "-80", "80.5"]:
		_is("«%s» не годится" % text, Tuning.check("mushroom.speed", text).has("error"), true)
	_is("90", Tuning.check("mushroom.speed", " 90 ").get("value"), 90)
	_is("50%", Tuning.check("bomb.bomb_damage", "50%").get("value"), 50)
	for text in ["150, 200, 250, 350, 400", "150;200;250;350;400", "150 200; 250,350 400"]:
		_is(text, Tuning.check("up.walls.step", text).get("value"), [150, 200, 250, 350, 400])
	for text in ["150, 200, 250, 350", "0, 200, 250, 350, 500", "150, 200, 250, 350, 9000"]:
		_is("«%s» не годится" % text, Tuning.check("up.walls.step", text).has("error"), true)
	_is("осады по возрастанию", Tuning.check("balance.SIEGES_FOR_LEVEL", "0, 4, 2, 6, 8").has("error"), true)
	for id in Tuning.ids().filter(func(x): return x.begins_with("balance.")):
		_is(id + " как в коде", Tuning._read_balance(id), Tuning.code(id))
	_is("Balance", [Balance.SHOP_HEALTH, Balance.LIFE, Balance.DIFFICULTY["boss"], Balance.SIEGES_FOR_LEVEL],
		[400, {"red": 2}, [0.8, 1.0, 1.15], [0, 2, 4, 6, 8]])
	for pair in [["-2,5", -2.5], ["-2.5 дБ", -2.5], ["−9", -9.0], ["0", 0.0]]:
		_is("громкость «%s»" % pair[0], Tuning.check("sound.Монета", pair[0]).get("value"), pair[1])
	for text in ["", "-90", "50", "тихо", "-5 -6"]:
		_is("громкость «%s» не годится" % text, Tuning.check("sound.Монета", text).has("error"), true)
	# без правок лавка та же, что была
	for pair in [["walls", 1000], ["vitality", 100], ["sword", 25], ["basket", 5], ["reach", 0.6], ["slide", 0.5], ["magnet", 14.0]]:
		_is("пять уровней " + pair[0], float(Balance.gain(pair[0], 5)), float(pair[1]))

func _files() -> void:
	_is("файла ещё нет", Tuning.read(Tuning.NEW), {})
	_is("ничего не меняли", Tuning.approve({"mushroom.speed": 80}), false)
	Tuning.approve({"mushroom.speed": 90})
	Tuning.approve({"mushroom.speed": 95, "up.walls.step": [150, 200, 250, 350, 400]})
	_is("New", Tuning.read(Tuning.NEW), {"mushroom.speed": 95, "up.walls.step": [150, 200, 250, 350, 400]})
	_is("Old", Tuning.read(Tuning.OLD), {"mushroom.speed": 90})
	_is("то же самое второй раз", Tuning.approve(Tuning.edits.duplicate()), false)
	_is("Old не затёрся", Tuning.read(Tuning.OLD), {"mushroom.speed": 90})
	_is("два уровня стен", Balance.gain("walls", 2), 350)
	print(Tuning.report(Tuning.edits))
	var cfg := ConfigFile.new()
	for pair in [["mushroom.speed", 10000], ["hero.speed", 0], ["king.damage", "сто"], ["чужое", 5], ["sound.Монета", 100], ["sound.Муха", -8.5], ["pick.Монета", 3], ["pick.Музыка_Король", 1], ["pick.Герой_ранен", 99], ["pick.Муха", 1], ["up.walls.step", [1, 2]], ["up.sword.step", [0, 5, 5, 5, 99]], ["balance.SIEGES_FOR_LEVEL", [0, 9, 3, 99, 5]]]:
		cfg.set_value("numbers", pair[0], pair[1])
	cfg.save("user://broken.cfg")
	_is("испорченный файл", Tuning.read("user://broken.cfg"), {"mushroom.speed": 120, "hero.speed": 70, "sound.Монета": 1.0, "sound.Муха": -8.5, "pick.Монета": 3, "up.sword.step": [3, 5, 5, 5, 10], "balance.SIEGES_FOR_LEVEL": [0, 3, 5, 9, 16]})
	Tuning.approve({})
	_is("всё как в игре", Tuning.edits, {})

# ── тайное слово ──
func _type(word: String, shift: bool = true) -> void:
	for letter in word:
		for down in [true, false]:
			var key := InputEventKey.new()
			key.physical_keycode = OS.find_keycode_from_string(letter)
			key.shift_pressed = shift
			key.pressed = down
			Input.parse_input_event(key)
		await get_tree().process_frame
	await _wait(0.2)

func _panel() -> AdminScreen:
	var found := get_tree().root.find_children("*", "AdminScreen", true, false).filter(func(s): return not s.is_queued_for_deletion())
	return found[0] if not found.is_empty() else null

func _esc() -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(0.2)

func _secret() -> void:
	var menu := await _open("res://UI/MainMenu/main.tscn")
	menu._on_settings_pressed()
	await _wait(0.3)
	var settings: SettingsScreen = menu.get_children().filter(func(c): return c is SettingsScreen)[0]
	_is("кнопки ещё нет", settings._admin.visible, false)
	await _type("LUKYAN", false)
	_is("без Shift не открывается", _panel() == null, true)
	await _type("LUKLUKYAN")
	_is("открылась", _panel() != null, true)
	await _shot("menu_fighters")
	for i in range(2, 8):
		_panel()._tabs.current_tab = i
		await _wait(0.2)
		await _shot("menu_page%d" % i)
	_panel()._tabs.current_tab = 8
	await _wait(0.2)
	await _shot("menu_tests")
	await _esc()
	_is("закрылась", _panel() == null, true)
	_is("настройки на месте", settings.visible, true)
	_is("кнопка появилась", settings._admin.visible and AdminScreen.is_shown(), true)
	await _shot("settings")
	await _type("LUKYAN")
	_is("спряталась", settings._admin.visible or AdminScreen.is_shown() or _panel() != null, false)
	await _esc()

# ── числа в идущей игре ──
func _live() -> void:
	Global.intro_seen = true
	Global.level = Levels.MEDIUM
	var g = await _open("res://game.tscn")
	var hero = Signals.player
	var mob = get_tree().get_nodes_in_group("mushrooms")[0]
	var house = g.get_node("House/MonsterHouse")
	_is("надписи в углу нет", g.find_children("*", "AdminMark", true, false)[0].text, "")
	_is("гриб", [mob.speed, mob.touch_damage, mob.get_node("Mob_health").health_bar.max_value], [80.0, 0.5, 300.0])
	_is("дом", house.home_hearth, 1100)
	g.call_king()
	_is("Король на среднем", [g.king.damage, g.king.stomp_damage, g.king.king_health], [28, 24, 2000])
	Tuning.testing = false
	g._toggle_pause()
	g.pause_menu._on_settings_button_pressed()
	await _wait(0.2)
	var settings = g.pause_menu.get_children().filter(func(c): return c is SettingsScreen)[0]
	await _type("LUKYAN")
	var p := _panel()
	var put := {"hero.speed": "150", "hero.max_health": "80", "hero.stick_damage": "20", "hero.slide_power": "80", "hero.rebound": "300",
		"mushroom.speed": "120", "mushroom.health": "400", "mushroom.touch_damage": "10", "mushroom.damage": "30",
		"game.first_house_health": "1650", "game.siege_speed": "60", "king.damage": "60", "king.king_health": "3000",
		"skeleton.max_health": "60", "bomb.bomb_damage": "20", "house.bomb_period": "12", "ball.side_damage": "40",
		"up.walls.step": "150, 200, 250, 350, 400", "up.vitality.price": "100; 100; 170; 270; 400",
		"balance.SHOP_HEALTH": "1000", "balance.LIFE.red": "5", "balance.DIFFICULTY.price": "80, 200, 120", "balance.DIFFICULTY.boss": "80, 200, 115",
		"game.night_time": "180", "game.skeleton_wave_count": "30", "game.lair_day": "9", "game.wanderer_interval": "10",
		"balance.SKELETON_BONES": "10", "mushroom.gold_coin_count": "10", "skeleton.gold_coin_count": "4", "mushroom.heart_chance": "30",
		"sound.Монета": "-12,5", "sound.Музыка_день": "-20", "sound.Ночной_лес": "5"}
	for id in put:
		p._fields[id].text = put[id]
		p._fields[id].text_changed.emit(put[id])
	p._fields["mushroom.speed"].text = "10000"
	p._fields["mushroom.speed"].text_changed.emit("10000")
	p._tabs.current_tab = 1
	await _wait(0.2)
	await _shot("game_upgrades")
	p._approve()
	_is("с ошибкой не применяется", Tuning.edits, {})
	_is("показана вкладка с ошибкой", p._tabs.current_tab, 0)
	await _wait(0.2)
	await _shot("game_error")
	p._fields["mushroom.speed"].text = "120"
	p._fields["mushroom.speed"].text_changed.emit("120")
	await _esc()
	_is("первый Esc только предупреждает", _panel() == p, true)
	p._approve()
	await _wait(0.2)
	await _shot("game_approved")
	_is("изменено", Tuning.edits.size(), put.size())
	_is("герой", [hero.speed, hero.stick_damage, hero.max_health, hero.health, hero.slide_power, hero.rebound], [150.0, 20, 80, 80, 0.8, 300])
	_is("гриб сразу", [mob.speed, mob.touch_damage, mob.damage, mob.get_node("Mob_health").health_bar.max_value], [120.0, 0.1, 30, 400.0])
	_is("дом сразу", [house.home_hearth, house.current_health, house.bomb_period, house.royal_bomb_period], [3300, 3300, 12.0, 9.0])
	_is("урон Короля сразу, здоровье — следующему", [g.king.damage, g.king.king_health], [48, 2000])
	_is("цена", Balance.cost("vitality", 0), {"bones": 200})
	_is("лавка", [Signals.shop.max_value_health, Balance.cost("life"), Balance.DIFFICULTY["price"]], [1000, {"red": 5}, [0.8, 2.0, 1.2]])
	Sounds.play("Монета", hero.global_position, 0.0)
	_is("громкость монеты", Sounds._self._pool.filter(func(x): return x.playing and x.stream == Sounds._self._streams["Монета"])[0].volume_db, -12.5)
	var now_music: String = Sounds._self._music_name
	_is("музыка сразу", [Sounds._self._music.volume_db, Sounds.db("Музыка_день")], [Sounds.db(now_music), -20.0])
	Sounds.try_out(now_music, -25.0)
	_is("проба музыки", Sounds._self._music.volume_db, -25.0)
	Sounds.refresh()
	_is("музыка вернулась", Sounds._self._music.volume_db, Sounds.db(now_music))
	Sounds.try_out("Музыка_ночная_осада", -14.0)
	_is("проба другой музыки", [Sounds._self._sample.volume_db, Sounds._self._sample.bus, Sounds._self._music.stream_paused], [-14.0, &"Музыка", true])
	Sounds.try_out("Собака", -9.0)
	_is("музыка снова играет", [Sounds._self._sample.volume_db, Sounds._self._music.stream_paused], [-9.0, false])
	await _variants(p, now_music)
	_is("ночь", [g.night_time, g.skeleton_wave_count, g.lair_day, g._wanderers.wait_time], [180.0, 30, 9, 10.0])
	_is("доходы", [Balance.SKELETON_BONES, mob.gold_coin_count, mob.heart_chance], [10, 10, 0.3])
	var sk = g._spawn_from_edge(g.siege_speed)
	_is("монет у нового", sk.gold_coin_count, 4)
	_is("новый скелет", [sk.max_health, absi(sk.speed - 60) <= 10], [60, true])
	var bomb = load("res://Building/monstr_bullet.tscn").instantiate()
	_is("новая бомба", bomb.bomb_damage, 0.2)
	bomb.free()
	var side = load("res://Player/Bullet/bullet.tscn").instantiate()
	_is("новый шар", side.side_damage, 40)
	side.free()
	p._load(Tuning.OLD, "Old")
	p._approve()
	_is("вернулся Old", Tuning.edits, {})
	_is("герой как был", [hero.speed, hero.stick_damage, hero.max_health, hero.slide_power], [100.0, 10, 100, 0.3])
	_is("Король как был", g.king.damage, 28)
	_is("дом как был", [house.home_hearth, house.current_health, house.royal_bomb_period], [1100, 1100, 4.5])
	_is("остальное как было", [Signals.shop.max_value_health, Balance.LIFE, Balance.DIFFICULTY["price"], g.night_time, g.lair_day, mob.gold_coin_count, roundi(mob.heart_chance * 1000)],
		[400, {"red": 2}, [0.8, 1.0, 1.2], 90.0, 7, 5, 120])
	_is("гриб как был", [mob.speed, mob.touch_damage, mob.damage], [80.0, 0.5, 25])
	_is("обычная игра сохраняется", g.get_node("Manager")._save_game("user://trial.cfg"), true)
	# «Проверка» в идущей игре
	p._tabs.current_tab = 8
	await _wait(0.1)
	var press := func(text: String): p.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(text))[0].pressed.emit()
	press.call("+500 золота")
	press.call("+500 костей")
	press.call("+10 звёзд")
	var hud = g.get_node("UI/HUD")
	_is("деньги", [hud.gold_count, hud.bones_bank_count, hud.skill_count], [500, 500, 10])
	var thrower = g.player
	var had := [hud.diamond_count, thrower.extra_balls, thrower.state]
	hud.diamond_count = 1
	thrower.extra_balls = 3
	thrower.state = thrower.ATTACK3
	_is("на один алмаз — вся корзина", thrower.balls_to_throw(), 4)
	thrower.bullet_damage()
	_is("бросок стоит один алмаз", [hud.diamond_count, thrower.balls_to_throw()], [0, 0])
	_is("алмаз дорожает с корзиной", range(6).map(func(n): return Balance.cost("diamond", n)["gold"]), [10, 15, 20, 25, 30, 35])
	hud.diamond_count = had[0]
	thrower.extra_balls = had[1]
	thrower.state = had[2]
	_is("теперь не сохраняется", g.get_node("Manager")._save_game("user://trial2.cfg") or FileAccess.file_exists("user://trial2.cfg"), false)
	await _wait(0.1)
	await _shot("game_tests")
	await _esc()
	_is("панель закрылась", _panel() == null and settings.visible, true)
	await _esc()
	await _esc()
	_is("игра идёт", get_tree().paused, false)

# ── другой звук вместо игрового ──
func _variants(p: AdminScreen, now_music: String) -> void:
	var s := Sounds._self
	var file := func(stream): return stream.resource_path.get_file()
	for sound in Sounds.VOLUME:
		for number in Sounds.variants(sound):
			var stream := s._stream(sound, number)
			_is("%s, вариант %d" % [sound, number], stream != null and stream.get_length() > 0.005 and file.call(stream).begins_with(sound + "_вар%d." % number), true)
	_is("вариантов у монеты", Sounds.variants("Монета").size(), 6)
	_is("у мухи нет", p._picks.has("pick.Муха"), false)
	var was := Tuning.edits.duplicate()
	var old := Tuning.read(Tuning.OLD)
	p._tabs.current_tab = 7
	p._picks["pick.Монета"].pressed.emit()
	_is("звучит первый вариант", [p._picks["pick.Монета"].text, file.call(s._sample.stream), s._sample.playing, s._sample.volume_db], ["вар 1", "Монета_вар1.wav", true, -12.5])
	_is("в игре ещё прежний", file.call(s._streams["Монета"]), "Монета.wav")
	var back := InputEventMouseButton.new()
	back.button_index = MOUSE_BUTTON_RIGHT
	back.pressed = true
	for i in 2: p._picks["pick.Монета"].gui_input.emit(back)
	_is("назад по кругу", p._picks["pick.Монета"].text, "вар 6")
	var game_music := s._music.stream
	p._picks["pick." + now_music].pressed.emit()
	_is("проба другой музыки вместо этой", [s._music.stream_paused, s._sample.playing, s._music.stream == game_music], [true, true, true])
	p._picks["pick.Ночной_лес"].pressed.emit()
	_is("проба другого леса", [s._music.stream_paused, s._ambient.stream_paused, file.call(s._sample.stream)], [false, s._ambient_name == "Ночной_лес", "Ночной_лес_вар1.mp3"])
	await _wait(0.2)
	_is("вкладка не шире экрана", p._tabs.size.x <= AdminScreen.WIDTH, true)
	var page: ScrollContainer = p._tabs.get_child(7)
	_is("звуки не шире страницы, вниз можно прокрутить", [page.get_h_scroll_bar().visible, page.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED], [false, true])
	print("звуки: высота %d из %d" % [page.get_child(0).get_combined_minimum_size().y, page.size.y])
	await _shot("game_sounds")
	p._approve()
	_is("вариант в игре", [Tuning.edits.get("pick.Монета"), file.call(s._streams["Монета"]), Tuning.read(Tuning.NEW).get("pick.Монета")], [6, "Монета_вар6.wav", 6])
	_is("музыка сменилась", [s._music.stream == s._streams[now_music], s._music.stream != game_music, s._music.playing, s._music.stream_paused, s._ambient.stream_paused], [true, true, true, false, false])
	_is("громкость прежняя", s._music.volume_db, Sounds.db(now_music))
	p._fill(was)
	_is("кнопка снова «игра»", p._picks["pick.Монета"].text, "игра")
	p._approve()
	_is("звук игры вернулся", [file.call(s._streams["Монета"]), s._music.stream == game_music, Tuning.edits], ["Монета.wav", true, was])
	Tuning._save(Tuning.OLD, old)  # дальше проверяется возврат к тому, что было до панели

# ── новая игра из «Проверки» ──
func _tests() -> void:
	var g = get_tree().current_scene
	g._toggle_pause()
	g.pause_menu._on_settings_button_pressed()
	await _wait(0.2)
	var settings = g.pause_menu.get_children().filter(func(c): return c is SettingsScreen)[0]
	settings._open_admin()
	await _wait(0.2)
	var p := _panel()
	Tuning.immortal = true
	p._tabs.current_tab = 8
	p.find_children("*", "Button", true, false).filter(func(b): return b.text == "Начать")[0].pressed.emit()
	g = await _open("", 1.5)
	for screen in g.get_children().filter(func(c): return c is StoryScreen): screen.close()
	await _wait(0.3)
	var hero = Signals.player
	_is("седьмой день", [g.current_day, g.sieges_won, g.upgrades["walls"]], [7, 6, 3])
	_is("лавка", [Signals.shop.max_value_health, Signals.shop.health], [400 + 6 * Balance.SHOP_PER_SIEGE + 600, 400 + 6 * Balance.SHOP_PER_SIEGE + 600])
	_is("сила героя", [hero.max_health, hero.health, hero.sword_bonus], [160, 160, 15])
	hero.take_damage(500, 0.0)
	hero.take_sting(5)
	_is("неуничтожим", [hero.health, hero.lives], [160, 3])
	Tuning.strong_shop = true
	Signals.shop.take_hit(99999, 100.0)
	_is("лавка стоит", [Signals.shop.health, g._defeated], [1, false])
	Tuning.strong_shop = false
	_is("ночь", g.skip_to_night(), true)
	_is("вторая ночь сразу", g.skip_to_night(), false)
	await _wait(3.0)
	_is("темно", snappedf(g.light.energy, 0.01), 0.9)
	_is("ночь идёт", [g.is_night(), g._siege_remaining > 0, snappedf(g.timer.wait_time, 1)], [true, true, 90.0])
	_is("Король", g.call_king(), true)
	hero.global_position.x = g.king.global_position.x - 300.0
	await _wait(1.5)
	await _shot("king_night")
	_is("логово пало", g.get_node_or_null("House/MonsterHouse2") == null or g.get_node("House/MonsterHouse2").is_destroyed, true)

# ── проба на болоте и его числа ──
func _swamp_test() -> void:
	Tuning.approve({"lame.king_health": 700, "yaga.broom_hit": 10, "crow.peck": 5, "balance.HATLESS_DAMAGE": 150})
	Places.now = 1
	Tuning.from_day = 6
	var g = await _open(Places.LIST[1]["scene"], 1.5)
	_is("шестой день на болоте", [g.current_day, Tuning.testing, g.yaga_now], [6, true, false])
	var crow := Crow.new()
	var witch := Yaga.new()
	var lame = load("res://Mobs/limping_king.gd").new()
	_is("числа болота", [lame.king_health, witch.broom_hit, crow.peck, Balance.HATLESS_DAMAGE], [700, 10, 5, 1.5])
	for node in [crow, witch, lame]: node.free()
	Tuning.approve({})

# ── обычная игра после проверочной ──
func _back_to_normal() -> void:
	await _open("res://UI/MainMenu/main.tscn")
	Places.start(get_tree(), 0)
	Global.intro_seen = true
	var g = await _open("")
	_is("снова первый день", [g.current_day, Tuning.testing, Tuning.immortal], [1, false, false])
	Saves.start(get_tree(), "user://trial.cfg")
	g = await _open("")
	_is("загрузка работает", [g.current_day, Tuning.testing], [1, false])
	await _loot_saved(g)

# Дом пал, награда ещё на земле, герой погиб и загрузился: награда должна быть в кошельке
func _loot_saved(g) -> void:
	var hud = g.get_node("UI/HUD")
	var house = g.get_node("House/MonsterHouse")
	var before: Array = [hud.gold_count, hud.diamond_count, hud.red_count]
	var reward: Dictionary = house.reward()
	var want := [before[0] + reward.gold + 3, before[1] + reward.diamond + 2, before[2] + reward.red]
	var saved := func(path: String) -> Array:
		var cfg := ConfigFile.new()
		cfg.load(path)
		return [cfg.get_value("hud", "gold"), cfg.get_value("hud", "diamond"), cfg.get_value("hud", "red")]
	Gold.spawn(g, Vector2(2500, 400), 3)   # просто добыча на земле, вдали от героя
	Diamond.spawn(g, Vector2(2500, 400), 2)
	house._on_destroyed()
	var manager = g.get_node("Manager")
	_is("сохранение, пока дом падает", [manager._save_game("user://loot1.cfg"), saved.call("user://loot1.cfg")], [true, want])
	await _wait(HouseFall.AGONY + 1.0)
	_is("награда вылетела", house.reward_pending if is_instance_valid(house) else false, false)
	_is("сохранение, когда награда на земле", [manager._save_game("user://loot2.cfg"), saved.call("user://loot2.cfg")], [true, want])
	Saves.start(get_tree(), "user://loot2.cfg")
	g = await _open("")
	hud = g.get_node("UI/HUD")
	_is("после загрузки награда в кошельке", [hud.gold_count, hud.diamond_count, hud.red_count], want)
	print("добыча: было %s, после загрузки %s" % [before, [hud.gold_count, hud.diamond_count, hud.red_count]])
	var ruin = g.get_node_or_null("House/MonsterHouse")  # рухнувший дом через полторы секунды удаляется сам
	_is("и дом руинами", ruin == null or ruin.is_destroyed, true)
