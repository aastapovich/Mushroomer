extends Node
# Хромой Король: позы (кадры), ход, удар, колено, стук бадиком, ярость, гибель

var out := ""
var tag := ""
var bad := 0
var g
var hero
var king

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
		"moves": await _moves()
		"fight": await _fight()
		"exit": await _exit()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

func _spawn(away: float) -> void:
	g.boss_state = g.Boss.ALIVE
	g._spawn_king(hero.position.x + away)
	king = g.king
	king._summon_left = 1000.0

# Кадры движения: сначала из обломков, потом шаг за шагом, замах, удар, колено, стук
func _moves() -> void:
	_spawn(330.0)
	await _wait(0.8)
	await _shot("01_come")
	await _until(func(): return king.move == king.Move.WALK, 3.0, "поднялся и пошёл")
	for i in 6:
		await _wait(0.2)
		await _shot("1%d_walk" % i)
	await _until(func(): return king.move == king.Move.SWING, 9.0, "подошёл и замахнулся")
	for i in 5:
		await _wait(0.17)
		await _shot("2%d_swing" % i)
	_expect(hero.global_position.x < king.global_position.x and absf(hero.global_position.x - king.global_position.x) < 100.0, "герой в пределах бадика")
	await _until(func(): return king.kneeling, 1.0, "припал на колено")
	await _wait(0.5)
	await _shot("30_kneel")
	await _until(func(): return king.move == king.Move.RISE, 3.0, "встал с колена")
	await _wait(0.25)
	await _shot("31_rise")
	hero.position.x = king.position.x + 160.0
	await _until(func(): return king.move == king.Move.TURN, 2.0, "замечает героя за спиной")
	await _until(func(): return king.direction == 1, 1.0, "повернулся")
	king._summon_left = 0.0
	king._start(king.Move.WALK)
	await _until(func(): return king.move == king.Move.KNOCK, 1.0, "стучит бадиком")
	await _wait(0.6)
	await _shot("40_knock")
	await _wait(1.6)
	_expect(get_tree().get_nodes_in_group("hunters").size() >= 3, "встали мёртвые")
	await _shot("41_dead_rise")

func _fight() -> void:
	_spawn(300.0)
	await _until(func(): return king.move == king.Move.WALK, 3.0, "вышел")
	var full: int = king.health
	king.take_damage(20)
	_expect(full - king.health == 7, "стоя — третья часть удара")
	full = king.health
	king.take_magic(40)
	_expect(full - king.health == 40, "молния бьёт сполна")
	Tuning.immortal = false
	hero.health = hero.max_health
	hero.anim.flip_h = false
	hero.flip_atack_collision.rotation_degrees = 0
	await _until(func(): return king.kneeling, 9.0, "отмахнулся и припал на колено")
	_expect(hero.health < hero.max_health or hero.lives < hero.max_lives, "бадик ранит героя")
	Tuning.immortal = true
	hero.position.x = king.position.x - 75.0   # подошёл
	await _wait(0.3)
	full = king.health
	Input.action_press("atack")
	await _wait(1.2)
	Input.action_release("atack")
	_expect(full - king.health >= 15, "палка достаёт Короля на колене: %d" % (full - king.health))
	await _shot("1_hit")
	king.take_magic(king.health - king.king_health / 2 + 10)
	_expect(king.raging, "ярость на половине")
	var swings := [0]
	await _until(func():
		if king._swings > swings[0]: swings[0] = king._swings
		return swings[0] == 1 and king.move == king.Move.SWING, 9.0, "в ярости бьёт второй раз подряд")
	await _wait(0.2)
	await _shot("2_rage")
	king.take_magic(99999)
	await _wait(0.35)
	await _shot("3_fall")
	await _until(func(): return g.boss_state == g.Boss.DEFEATED, 6.0, "пал, бой окончен")
	await _wait(0.6)
	_expect(not is_instance_valid(g.horde), "войска нет")
	await _shot("4_fallen")

# Терем рушится — Король выходит сам
func _exit() -> void:
	g.boss_state = g.Boss.SLEEPING
	g.current_day = 3
	g._awaken_houses()
	var house = g.get_node("House/MonsterHouse2")
	if house.dormant: house.awaken()
	hero.position.x = house.position.x + 260.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(0.5)
	_clear()
	house.take_damage(99999)
	await _until(func(): return is_instance_valid(g.king), 14.0, "Король вышел из обломков")
	king = g.king
	_clear()
	await _wait(0.9)
	await _shot("1_out")
	await _until(func(): return king.move == king.Move.WALK, 4.0, "встал")
	await _wait(0.8)
	await _shot("2_walks")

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
