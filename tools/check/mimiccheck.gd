extends Node
# Мимика Лукьяна: враг, удар, усталость, находка, победа, скука. Снимки — кусок экрана с героем. И не мешает ли поза бить и ходить

var out := ""
var tag := ""
var bad := 0
var g
var hero
var face: HeroFace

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
	if tag == "menu":
		await _menu()
		print("DONE %s bad=%d" % [tag, bad])
		tree.quit()
		return
	Global.intro_seen = true
	tree.change_scene_to_file("res://game.tscn")
	await _wait(1.5)
	g = tree.current_scene
	if g.cutscene: g.cutscene.skipped = true
	await _wait(1.0)
	hero = Signals.player
	face = hero.rig.face
	for group in ["skeletons", "mushrooms"]:
		for mob in tree.get_nodes_in_group(group): mob.queue_free()
	hero.position.x = 700.0
	hero.get_node("Camera2D").zoom *= 3.0
	hero.get_node("Camera2D").reset_smoothing()
	await _wait(0.8)
	for layer in g.find_children("*", "CanvasLayer", true, false):
		if layer.layer > 0: layer.visible = false   # подсказки закрывают лицо
	g.light.enabled = false      # днём и без тени леса лицо виднее
	await _shot("0_calm")
	match tag:
		"foe": await _foe()
		"hurt": await _hurt()
		"joy": await _joy()
		"bored": await _bored()
	print("DONE %s bad=%d" % [tag, bad])
	tree.quit()

# В главном меню и под настройками герой поглядывает на нас
func _menu() -> void:
	var tree := get_tree()
	tree.change_scene_to_file("res://UI/MainMenu/main.tscn")
	await _wait(1.0)
	var menu = tree.current_scene
	face = menu._figures[0].get_node("AnimatedSprite2D/Rig").face
	await _until(func(): return face._trick == "glance", 4.0, "покосился на нас")
	await _wait(1.3)
	_expect(face._now.look.x < -0.4 and face._now.smile > 0.5, "и улыбнулся")
	_whole("1_glance")
	for trick in ["squint", "basket"]:
		face._trick = trick
		face._trick_time = 0.0
		await _wait(1.4)
		_whole("2_" + trick)
	menu._on_settings_pressed()
	face._trick = "glance"
	face._trick_time = 0.0
	await _wait(1.3)
	_expect(face._now.look.x < -0.4, "и под настройками")
	_whole("3_settings")

func _whole(what: String) -> void:
	RenderingServer.force_draw()
	get_tree().root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])

func _foe() -> void:
	var sk = g._spawn_from_edge(60)
	sk.position.x = hero.position.x + 280.0
	await _until(func(): return face._foe != null, 1.0, "заметил скелета")
	await _wait(0.2)
	_expect(face._now.wide > 0.6, "удивился")
	await _shot("1_sees")
	await _wait(0.7)
	_expect(face.stance > 0.8 and face._now.angry > 0.8, "изготовился")
	await _shot("2_ready")
	Input.action_press("atack")
	await _wait(0.1)
	Input.action_release("atack")
	_expect(hero.state == hero.ATTACK and face.stance == 0.0, "бьёт сразу")
	await _shot("3_strikes")
	hero.anim.flip_h = true
	await _wait(1.0)
	_expect(face._now.turn < -0.4 and face.stance < 0.1, "враг за спиной — оглянулся")
	await _shot("4_behind")
	sk.queue_free()
	await _wait(1.0)
	_expect(face._now.angry < 0.1, "успокоился")

func _hurt() -> void:
	hero.max_health = 100
	hero.health = 60
	hero.take_damage(12, hero.global_position.x + 40.0)
	await _wait(0.25)
	_expect(face._shut == "wince", "зажмурился")
	await _shot("1_wince")
	await _wait(0.35)
	await _shot("2_wink")
	hero.health = 20
	hero.recovery_health = 0.0
	await _wait(1.6)
	_expect(face.weary > 0.9, "устал")
	for i in 3:
		await _shot("3_weary_%d" % i)
		await _wait(0.35)
	Input.action_press("right")
	await _wait(0.4)
	_expect(absf(hero.velocity.x) > 90.0, "идёт с той же скоростью")
	await _shot("4_walks")
	Input.action_release("right")
	hero.put_hat(false)
	await _wait(0.8)
	await _shot("5_no_hat")
	hero.puppet = true
	await _wait(1.2)
	_expect(face.weary < 0.1, "в сценке спокоен")
	hero.puppet = false
	hero.health = 100
	await _wait(1.2)
	_expect(face.weary < 0.1, "отдохнул")

func _joy() -> void:
	Diamond.spawn(g, hero.global_position + Vector2(110, -40), 1, 1.0, 2.0)
	await _wait(0.6)
	_expect(face._prize != null and face._now.wide > 0.5, "увидел алмаз")
	await _shot("1_sees")
	for piece in get_tree().get_nodes_in_group("loot"): piece.global_position = hero.global_position
	await _until(func(): return face._joy < 0.5, 1.0, "обрадовался")
	await _wait(0.3)
	await _shot("2_laughs")
	await _wait(1.6)
	face.triumph()
	for i in 3:
		await _wait(0.3)
		await _shot("3_wins_%d" % i)
	await _wait(2.5)
	_expect(face.raised < 0.05 and face._now.smile < 0.1, "отпраздновал")

func _bored() -> void:
	_expect(face._trick == "", "сразу не скучает")
	for trick in [["yawn", 3.0], ["basket", 2.0], ["around", 1.0], ["glance", 1.2]]:
		face._idle = 100.0
		face._bored_at = 0.0
		await _until(func(): return face._trick != "", 0.5, "заскучал")
		face._trick = trick[0]
		face._trick_time = 0.0
		await _wait(trick[1])
		await _shot("1_" + trick[0])
		await _until(func(): return face._trick == "", 6.0, "перестал")
		_expect(face._bored_at - face._idle > 20.0, "не чаще раза в двадцать секунд")
	face._bored_at = 0.0
	await _wait(0.3)
	Input.action_press("left")
	await _wait(0.1)
	_expect(face._trick == "" and hero.velocity.x < -50.0, "нажали клавишу — скука прошла")
	Input.action_release("left")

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
	RenderingServer.force_draw()
	var root := get_tree().root
	var picture := root.get_texture().get_image()
	var k := picture.get_height() / 720.0
	var at: Vector2 = root.get_final_transform() * hero.get_global_transform_with_canvas().origin
	var size := Vector2i(Vector2(460, 420) * k)
	picture.get_region(Rect2i(Vector2i(at) - Vector2i(size.x / 2, size.y * 2 / 3), size)).save_png("%s/%s_%s.png" % [out, tag, what])
