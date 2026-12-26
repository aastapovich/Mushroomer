extends Node
# Ворона: каркает, кидается, уносит шляпу на свою корягу; два удара по коряге или молния возвращают; палка сбивает на подлёте; корзина и подкат спасают; утром новая шляпа. И тень Яги на воде

var out := ""
var tag := ""
var bad := 0
var g
var hero
var crow: Crow
var snag: Snag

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
	g._crow_left = 1000.0       # выпускаем сами
	g._shop_crow_left = 1000.0
	g._yaga_left = 1000.0
	g._wanderers.paused = true
	for mob in tree.get_nodes_in_group("skeletons"): mob.queue_free()
	hero.position.x = 1500.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(0.6)
	snag = g._snags[0]
	hero.position.x = snag.position.x + 600.0
	match tag:
		"steal", "look4x3", "look32x9": await _steal()
		"guard": await _guard()
		"days": await _days()
		"shop", "shop4x3", "shop32x9": await _shop()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

# Подпускает и ждёт, пока кинется
func _lure() -> void:
	if not is_instance_valid(crow):
		crow = g.send_crow(snag)
		await _until(func(): return crow.step == Crow.Step.SIT, 3.0, "села на корягу")
	hero.position.x = snag.position.x + 230.0
	hero.velocity = Vector2.ZERO
	crow._rest = 0.0
	await _until(func(): return crow.step == Crow.Step.WARN, 2.0, "каркнула")

func _steal() -> void:
	crow = g.send_crow(snag)
	await _until(func(): return crow.step == Crow.Step.SIT, 3.0, "села на корягу")
	hero.position.x = snag.position.x + 340.0
	await _wait(0.8)
	_expect(crow.step == Crow.Step.SIT, "далеко — сидит")
	await _shot("1_sits")
	await _lure()
	await _wait(0.3)
	await _shot("2_caws")
	await _until(func(): return crow.step == Crow.Step.DIVE, 2.0, "кинулась")
	await _wait(0.3)
	await _shot("3_dives")
	await _until(func(): return crow.has_hat, 2.0, "сорвала шляпу")
	_expect(not hero.hat, "герой без шляпы")
	await _wait(0.3)
	await _shot("4_steals")
	await _until(func(): return crow.step == Crow.Step.SIT, 6.0, "вернулась на корягу")
	await _wait(0.3)
	await _shot("5_wears")
	_expect(g.own_goal().begins_with("Ворона сидит"), "цель про шляпу")
	var health: int = hero.health
	hero.take_damage(10)
	_expect(hero.health == health - 12, "без шляпы больнее: %d" % (health - hero.health))
	await _wait(5.0)
	_expect(crow.has_hat and crow.step == Crow.Step.SIT, "сидит и ждёт")
	var gold := _coins_near()
	hero.position.x = snag.position.x + 52.0
	hero.velocity = Vector2.ZERO
	await _wait(0.3)
	await _strike(func(): return crow._hits == 1, "первый удар по коряге")
	await _shot("6_first")
	_expect(crow.has_hat, "держится за шляпу")
	await _wait(0.5)
	await _strike(func(): return crow.step == Crow.Step.TUMBLE, "второй удар")
	await _wait(0.15)
	await _shot("7_falls")
	await _until(func(): return hero.hat, 2.0, "шляпа вернулась")
	_expect(_coins_near() > gold, "монеты посыпались")
	await _wait(0.2)
	await _shot("8_back")
	await _until(func(): return not is_instance_valid(crow), 5.0, "улетела")
	_expect(snag.bird == null, "ветка свободна")

func _guard() -> void:
	await _lure()
	Input.action_press("block")
	await _until(func(): return crow.step == Crow.Step.BACK, 4.0, "отлетела от корзины")
	_expect(hero.hat, "корзина спасла шляпу")
	await _shot("1_block")
	Input.action_release("block")
	await _until(func(): return crow.step == Crow.Step.SIT, 6.0, "вернулась на ветку")
	await _lure()
	await _until(func(): return crow.step == Crow.Step.DIVE, 2.0, "кинулась снова")
	await _until(func(): return crow._time > crow._flight - 0.36, 1.0, "подлетает")
	await _strike(func(): return crow.step == Crow.Step.TUMBLE, "палка сбивает на подлёте")
	_expect(hero.hat, "шляпа на месте")
	await _until(func(): return not is_instance_valid(crow), 5.0, "улетела")
	await _lure()
	await _until(func(): return crow.has_hat and crow.step == Crow.Step.SIT, 8.0, "унесла")
	hero._zap(crow, 50.0)
	await _wait(0.2)
	hero._zap(crow, 50.0)
	_expect(not crow.has_hat, "молния тоже достаёт")
	await _until(func(): return hero.hat, 2.0, "шляпа вернулась")
	await _until(func(): return not is_instance_valid(crow), 5.0, "улетела")
	await _lure()
	await _until(func(): return crow.has_hat and crow.step == Crow.Step.SIT, 8.0, "унесла опять")
	g.skip_to_night()
	await _until(func(): return not is_instance_valid(crow), 90.0 if g._siege_coming else 8.0, "ночью улетает")
	_expect(not hero.hat, "и шляпу уносит")

func _days() -> void:
	g.current_day = 1
	g._crow_left = 0.0
	await _wait(0.5)
	_expect(_crows() == 0, "в первый день ворон нет")
	g.current_day = 2
	await _wait(3.5)
	_expect(_crows() == 1, "на второй — одна")
	g.current_day = 4
	await _wait(3.5)
	_expect(_crows() == 2, "на четвёртый — две")
	g.current_day = 5
	hero.put_hat(false)
	g._hat_day = 5
	_expect(not g.new_hat_waits(), "в тот же день новой не дают")
	var cfg := ConfigFile.new()
	g.save_own(cfg)
	hero.put_hat(true)
	g.load_own(cfg)
	_expect(not hero.hat and g._hat_day == 5, "сохранение помнит, что шляпы нет")
	g.current_day = 6
	_expect(g.new_hat_waits(), "утром у лавочника новая")
	await _shot("1_goal")
	hero.position.x = Signals.shop.global_position.x + 60.0
	await _wait(0.5)
	await _shot("2_new_hat")
	await _until(func(): return hero.hat, 3.0, "надел новую")
	hero.position.x = 1700.0
	hero.get_node("Camera2D").reset_smoothing()
	g.call_yaga()
	await _wait(0.3)
	_expect(get_tree().get_nodes_in_group("crows").all(func(c): return c.step == Crow.Step.LEAVE), "при Яге улетают")
	Tuning.immortal = true
	for i in 3:
		await _wait(1.3)
		await _shot("3_yaga_%d" % i)

# Та, что кружит над лавкой
func _shop() -> void:
	var shop: float = Signals.shop.global_position.x
	hero.position.x = shop + 700.0
	hero.get_node("Camera2D").reset_smoothing()
	g.current_day = 1
	g._shop_crow_left = 0.0
	await _wait(0.5)
	_expect(_crows() == 0, "в первый день её нет")
	g.current_day = 2
	await _wait(0.3)
	_expect(_crows() == 1, "на второй прилетает")
	crow = get_tree().get_first_node_in_group("crows")
	await _until(func(): return crow.step == Crow.Step.SIT, 3.0, "закружила")
	await _wait(3.0)
	_expect(crow.step == Crow.Step.SIT and hero.hat, "герой далеко — просто кружит")
	hero.position.x = shop + 120.0
	hero.velocity = Vector2.ZERO
	hero.get_node("Camera2D").reset_smoothing()
	crow._rest = 2.5
	for i in 3:
		await _wait(0.7)
		await _shot("1_round_%d" % i)
	await _until(func(): return crow.step == Crow.Step.WARN, 3.0, "каркнула")
	await _wait(0.4)
	await _shot("2_caws")
	await _until(func(): return crow.has_hat, 3.0, "сорвала шляпу")
	await _wait(0.4)
	await _shot("3_steals")
	_expect(not hero.hat and g.own_goal().begins_with("Ворона кружит"), "цель про шляпу")
	await _until(func(): return crow.step == Crow.Step.SIT, 5.0, "вернулась на круг")
	for turn in 2:
		await _until(func(): return crow.step == Crow.Step.TAUNT, 9.0, "дразнится")
		for i in 4:
			await _wait(0.4)
			await _shot("4_taunt_%d%d" % [turn, i])
		await _until(func(): return crow.step == Crow.Step.SIT, 3.0, "снова наверх")
		_expect(crow.has_hat, "без удара шляпу не отдаёт")
	await _until(func(): return crow.step == Crow.Step.TAUNT, 9.0, "дразнится ещё")
	await _until(func(): return crow.global_position.distance_to(hero.rig.hat_at()) < 130.0, 2.0, "подлетела близко")
	await _strike(func(): return crow.step == Crow.Step.TUMBLE, "сбил палкой")
	await _shot("5_falls")
	await _until(func(): return hero.hat, 3.0, "шляпа вернулась")
	await _until(func(): return not is_instance_valid(crow), 5.0, "улетела")
	_expect(g._shop_crow_left > 15.0, "другая будет не сразу")
	crow = g.send_shop_crow()
	await _until(func(): return crow.step == Crow.Step.SIT, 3.0, "прилетела другая")
	g.skip_to_night()
	await _until(func(): return not is_instance_valid(crow), 90.0 if g._siege_coming else 8.0, "ночью улетает")

func _crows() -> int:
	return get_tree().get_nodes_in_group("crows").size()

# Настоящий удар: клавишей, лицом к ней
func _strike(done: Callable, what: String) -> void:
	while hero.state != hero.MOVE or not hero.atack_cooldown or hero.waits:   # прошлый взмах закончен
		await get_tree().physics_frame
	hero.anim.flip_h = crow.global_position.x < hero.global_position.x
	hero.flip_atack_collision.rotation_degrees = 180 if hero.anim.flip_h else 0
	Input.action_press("atack")
	await _until(func(): return not is_instance_valid(crow) or done.call(), 1.2, what)
	Input.action_release("atack")

# Вместе с кошельком: монеты падают рядом с героем, и он успевает их подобрать
func _coins_near() -> int:
	return g.get_node("UI/HUD").gold_count + get_tree().get_nodes_in_group("loot").filter(func(c): return c is Gold and not c._gone).size()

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
