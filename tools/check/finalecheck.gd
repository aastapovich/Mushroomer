extends Node
# Конец первого уровня: Лукьян стоит, пока лавка не скроется, потом по монетам до края карты. И бомба при подкате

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
	Lang._apply("en" if tag.begins_with("en") else "ru")
	Global.intro_seen = true
	tree.change_scene_to_file("res://game.tscn")
	await _wait(1.5)
	var g = tree.current_scene
	for screen in g.get_children():   # страница «Задание» первого дня
		if screen is StoryScreen: screen.queue_free()
	tree.paused = false
	var hero = Signals.player
	_bomb(hero)
	for spot in [830.0, 3100.0, 3800.0]:   # к концу игры грибницы уже выросли
		var patch := Mycelium.new()
		patch.game = g
		patch.position = Vector2(spot, Gib.GROUND)
		g.get_node("House").add_child(patch)
		g._mycelia[spot + 0.5] = patch
	g.boss_state = g.Boss.DEFEATED
	g._play_farewell()
	while g.cutscene._caption.text != Story.FAREWELL_SCENE[0] and g.cutscene._caption.text != Lang.t(Story.FAREWELL_SCENE[0]):
		await _wait(0.1)   # за чёрным экраном героя ставят к лавке
	var stood: float = hero.global_position.x
	Input.action_press("right")   # игрок жмёт — герой всё равно стоит
	var shots := 0
	var time := 0.0
	while g.cutscene and time < 45.0:
		await _wait(0.1)
		time += 0.1
		if tag == "esc" and time > 3.0 and g.cutscene: g.cutscene.skipped = true
		if absf(hero.global_position.x - stood) > 2.0 and g.cutscene:
			_expect(false, "герой стоит, пока лавка не ушла"); break
		if shots == 0 and g.cutscene and g.cutscene.get_child(0) is WowShot:   # лицо крупно: спокоен, лавка встаёт, «Ого!», потом общий вид
			shots = 1
			await _shot("1_face0")
			await _wait(0.5)
			await _shot("1_face1")
			await _wait(0.6)
			await _shot("1_face2")
			for i in 60:   # окно может идти медленнее
				if g.cutscene.get_child(0) is WowShot: await _wait(0.1)
			await _wait(0.4)
			_expect(not g.cutscene.get_child(0) is WowShot, "крупный план кончился")
			await _shot("1_wow")
		if shots == 1 and g.cutscene and g.cutscene._walking: shots = 2; await _wait(2.2); await _shot("2_leaving")
	print("  ушла за %.1f с" % time)
	_expect(g.cutscene == null, "сценка закончилась")
	_expect(g.chasing, "началась погоня")
	var seen: bool = (g.get_viewport().get_canvas_transform() * (Signals.shop.global_position - Vector2(260, 0))).x < g.get_viewport_rect().size.x
	_expect(not Signals.shop.visible or not seen, "лавки в кадре нет")
	await _wait(0.8)
	await _shot("3_chase")
	_expect(not g.get_node("Manager")._save_game(), "в погоне не сохраняемся")
	var gold: int = g.get_node("UI/HUD").gold_count
	var health: int = hero.health
	Input.action_press("run")
	Engine.time_scale = 4.0
	time = 0.0
	while g.cutscene == null and time < 20.0:
		await _wait(0.1)
		time += 0.1
	Engine.time_scale = 1.0
	await _wait(0.4)           # стоп-кадр от удара мог вернуть ускорение
	Engine.time_scale = 1.0
	Input.action_release("run"); Input.action_release("right")
	_expect(g.cutscene is LeaveScene, "у края карты начался переход")
	_expect(g.get_node("UI/HUD").gold_count > gold + 20, "монеты по дороге собраны")
	_expect(g.get_node("UI/HUD").diamond_count >= 2 and g.get_node("UI/HUD").red_count == 1, "два синих алмаза и красный подобраны")
	_expect(Global.road_loot.get("gold", 0) >= g.get_node("UI/HUD").gold_count - gold and Global.road_loot.get("red", 0) == 1, "собранное уходит на второй уровень")
	print("  бегом %.0f с" % (time * 4.0))
	_expect(hero.health >= health, "по дороге никто не ранил")
	print("  монет: ", g.get_node("UI/HUD").gold_count - gold)
	await _wait(0.5)
	_expect(is_instance_valid(g) and g.is_inside_tree(), "затемнение ещё идёт")
	await _shot("4_edge")
	var scene = g.cutscene
	var shot = null
	for i in 100:
		await _wait(0.1)
		if not is_instance_valid(scene): break
		var found = scene.get_children().filter(func(c): return c is BasketShot)
		if not found.is_empty(): shot = found[0]; break
	_expect(shot != null, "корзина крупно")
	if tag == "esc" and shot:   # здесь — пробелом: сразу подмигивает
		for i in 4:
			await _wait(0.4)
			scene._next = true
		await _wait(0.3)
		_expect(shot._open[1] == 0.0 and shot._open[0] == 1.0 and shot._wink > 0.9, "пробел — и гриб подмигнул")
	for mark in [["5_dark", 0.1], ["5_back", 1.2], ["5_turn1", 1.3], ["5_turn2", 0.2], ["5_turn3", 0.1], ["5_sleep", 0.8], ["5_peek", 0.7]]:
		await _wait(mark[1])
		await _shot(mark[0])
	for i in 100:
		if is_instance_valid(shot) and shot._wink < 1.0: await _wait(0.05)
	await _wait(0.2)
	await _shot("5_wink")
	time = 0.0
	while time < 8.0 and not tree.current_scene is HomeScene:
		await _wait(0.1)
		time += 0.1
	_expect(tree.current_scene is HomeScene and Home.passed == 1, "после погони — домой")
	await _wait(1.0)
	if tree.current_scene is HomeScene: tree.current_scene.skipped = true   # что дома, смотрит homecheck
	time = 0.0
	while time < 8.0 and (tree.current_scene == null or tree.current_scene.scene_file_path != "res://swamp.tscn"):
		await _wait(0.1)
		time += 0.1
	await _wait(2.5)
	await _shot("6_next")
	_expect(tree.current_scene.scene_file_path == "res://swamp.tscn", "из дома — на болото")
	_expect(tree.current_scene.cutscene != null and tree.current_scene.current_day == 1, "болото начинается со сценки")
	_expect(tree.current_scene.get_node("UI/HUD").gold_count >= Global.road_loot["gold"], "монеты с дороги при нём")
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

# Подкат: половина урона, скольжение не прерывается. Удары врагов подкат по-прежнему не замечает
func _bomb(hero) -> void:
	hero.health = 100
	hero.state = hero.SLIDE
	hero.take_damage(30, hero.global_position.x + 50.0)
	_expect(hero.health == 100, "обычный удар в подкате мимо")
	hero.take_damage(60, hero.global_position.x + 50.0, 360.0, 340.0, true)
	_expect(hero.health == 70 and hero.state == hero.SLIDE, "бомба в подкате снимает половину: %d" % hero.health)
	hero.state = hero.MOVE
	hero.take_damage(60, hero.global_position.x + 50.0, 360.0, 340.0, true)
	_expect(hero.health == 10 and hero.state == hero.DAMAGE, "бомба без подката — полностью: %d" % hero.health)
	hero.health = hero.max_health
	hero.state = hero.MOVE

func _expect(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
