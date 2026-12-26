extends Node
# Как появляются враги: грибы и скелеты вылезают из земли, пока лезут — не ранят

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
	Global.intro_seen = true
	Places.now = 1 if tag == "swamp" else 0
	tree.change_scene_to_file("res://swamp.tscn" if tag == "swamp" else "res://game.tscn")
	await _wait(1.5)
	g = tree.current_scene
	hero = Signals.player
	g._wanderers.paused = true
	g._sky._day_time = 60.0
	g.set_night(false, 0.1)
	Tuning.immortal = true
	if tag == "death":
		await _death()
		return
	await _mushroom()
	if tag == "swamp":
		await _king(3.0, 1.3)
	else:
		await _static_bones()
		await _edge()
		await _king(4.0, 2.2)
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

# Погиб в воздухе или с ударом наготове — всё равно падает, и игра уходит в меню
func _death() -> void:
	Tuning.immortal = false
	for way in ["air", "strike"]:
		hero.lives = 0
		hero.health = 1
		if way == "air":
			hero.take_damage(50, hero.global_position.x + 30.0, 450.0, 420.0)
		else:
			hero.state = hero.ATTACK
			await _wait(0.25)
			hero._strikes.append(hero.ATTACK1)
			hero.animation.play("Atack")
			hero.animation.seek(0.45, true)
			hero.take_damage(50)
		await _wait(0.9)
		await _shot(way)
		var end := Time.get_ticks_msec() + 9000
		while get_tree().current_scene == g and Time.get_ticks_msec() < end:
			await get_tree().process_frame
		_expect(get_tree().current_scene != g, "погиб (%s): игра закончилась" % way)
		if get_tree().current_scene == g:
			print("  застыл: жив %s, здоровье %d, анимация %s, состояние %d" % [hero.alive, hero.health, hero.animation.current_animation, hero.state])
		await _wait(0.5)
		get_tree().change_scene_to_file("res://game.tscn")
		await _wait(1.5)
		g = get_tree().current_scene
		hero = Signals.player
	print("DONE %s bad=%d" % [tag, bad])
	get_tree().quit()

func _mushroom() -> void:
	var m = g.get_node("Mobs/Mushroom2" if tag == "forest" else "Mobs/Mushroom1")
	m.pause_respawn = 0.3
	_stand(m.position.x - 420.0)
	await _wait(0.4)
	m.take_damage(100000)
	await _until(func(): return m.state == m.State.DEATH)
	var fell := Time.get_ticks_msec()
	while m.state != m.State.GROW and Time.get_ticks_msec() - fell < 20000:
		await get_tree().process_frame
	var rest: float = (Time.get_ticks_msec() - fell) / 1000.0
	print("  гриб вырос через %.1f с" % rest)
	_expect(rest > 8.0 if tag == "swamp" else rest < 6.0, "на болоте гриб отдыхает дольше: %.1f с" % rest)
	_stand(m.home_origin - 60.0)     # прямо рядом: растущий гриб не должен ранить
	var health: int = hero.health
	m.take_damage(50)
	_expect(m.get_node("Mob_health").health == m.get_node("Mob_health/HealthBar").max_value, "растущий гриб неуязвим")
	await _film("mushroom", func(): return m.state == m.State.GROW)
	_expect(hero.health == health, "растущий гриб не ранит")
	_expect(m.rig._parts["body"].material == null and m.rig._parts["eyes"].material is CanvasItemMaterial, "материалы гриба вернулись")
	await _wait(1.0)
	_expect(m.state != m.State.GROW and m.flip_light.visible, "гриб живёт дальше: %d" % m.state)

func _static_bones() -> void:
	var sk = g.get_node("Mobs/Skeleton_l")
	_stand(sk._home_x + 260.0)
	await _wait(0.3)
	sk.death()
	_stand(sk._home_x + 330.0)   # ближе 250 он не вернётся
	await _until(func(): return sk.alive and sk.rig.has_meta(Climb.RISING))
	await _film("static", func(): return sk.rig.has_meta(Climb.RISING))
	await _wait(0.5)
	_expect(sk.velocity.x != 0.0 and not sk.disable_hit_box.disabled, "вернулся и пошёл")

func _edge() -> void:
	_stand(-5200.0)
	await _wait(0.3)
	g.skeleton_l_r = false
	var sk = g._spawn_from_edge(80)
	await _film("edge", func(): return sk.rig.has_meta(Climb.RISING))
	await _wait(0.5)
	_expect(sk.velocity.x > 0.0, "пошёл к лавке")
	g.skeleton_l_r = false
	var victim = g._spawn_from_edge(80)
	await _wait(0.4)
	victim.death()
	await _shot("edge_killed")
	_expect(not victim.rig.has_meta(Climb.RISING), "убит на полпути")
	await _wait(3.0)
	_expect(not is_instance_valid(victim), "убитый на полпути исчез")

func _king(watch: float, rise: float) -> void:
	_stand(-2300.0)
	await _wait(0.3)
	g._spawn_king(-2000.0)
	var king = g.king
	var body = king.look if tag == "swamp" else king.rig
	await _film("king", func(): return body.has_meta(Climb.RISING), rise / 6.0)
	await _wait(watch - rise)
	_expect(king.alive and not king.hurt_shape.disabled and king.lights.visible, "Король вышел")
	await _shot("king_after")

# Шесть кадров, пока враг лезет
func _film(what: String, rising: Callable, every: float = 0.16) -> void:
	_expect(rising.call(), what + " лезет из земли")
	var n := 0
	while rising.call() and n < 12:
		await _shot("%s_%d" % [what, n])
		n += 1
		await _wait(every)
	await _wait(0.1)
	await _shot("%s_end" % what)
	_expect(not rising.call(), what + " вылез")

func _stand(x: float) -> void:
	hero.global_position.x = x
	hero.get_node("Camera2D").reset_smoothing()

func _until(ready: Callable) -> void:
	var end := Time.get_ticks_msec() + 14000
	while not ready.call():
		await get_tree().process_frame
		if Time.get_ticks_msec() > end:
			_expect(false, "не дождался")
			return

func _expect(ok: bool, what: String) -> void:
	print("  ", "ok " if ok else "", what)
	if not ok:
		bad += 1
		print("FAIL ", what)

func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame

func _shot(what: String) -> void:
	RenderingServer.force_draw()
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
