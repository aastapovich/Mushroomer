extends Node
# Режиссёр трейлера: ставит сцену в настоящей игре и водит свою камеру.
# Запускает tools/trailer/trailer.py:  -- shot=имя lang=ru|en seed=N
# Время — кадры фильма (60 в секунду), а не время игры: замедление не сбивает камеру.
# Планы: open, intro, fight, grow, siege, house, king (функции _shot_…)

const FPS := 60.0
const BOTTOM := 698.0       # нижний край кадра на карте: земля всегда у низа экрана
const TREE_X := -5101.0     # сердце первого дома (дом в -4700, дерево на 400 левее)
const SHOP_X := 0.0
const NIGHT := 0.62         # темнота ночи в кадре; в игре 0.9 — для видео темновато
const REACH := 80.0         # отсюда палка достаёт врага
const SHOTS := ["open", "intro", "fight", "grow", "siege", "house", "king", "end", "cover"]  # cover — кадры для обложки, не кино
# Титры: [имя, по-русски, по-английски]. Английский вычитывает помощник автора
const TITLES := [
	["t1", "В глухой чаще стоит лавка…", "Deep in the woods stands an Emporium…"],
	["t3", "Палка. Корзина. Лапти.", "A stick. A basket. Bast shoes."],
	["t4", "Отстрой лавку", "Rebuild the Emporium"],
	["t5", "Каждую ночь их больше", "Every night there are more"],
	["t6", "Найди, где бьётся сердце чащи", "Find where the heart of the thicket beats"],
	["t7", "Король проснулся", "The King has awoken"],
]
const STORE := ["Уже на itch.io", "Out now on itch.io"]
const TITLE_Y := 150.0      # середина доски титра в кадре 1280×720: верхняя треть, над схваткой

var opt := {}
var g: Node                 # игра
var hero: CharacterBody2D
var house: Node2D
var cam: Camera2D
var shade: ColorRect        # затемнение для начала и конца
var frame := 0
var track_x: Array = []     # [секунда, x] — куда смотрит камера. Пусто — едет за героем (follow)
var track_zoom: Array = []  # [секунда, увеличение]
var track_bottom: Array = []  # [секунда, нижний край кадра на карте]; пусто — BOTTOM
var track_dark: Array = []  # [секунда, темнота 0..1]
var events: Array = []      # [секунда, что сделать]
var follow: Node2D          # за кем едет камера, если track_x пуст
var lead := 0.0             # насколько камера смотрит вперёд героя
var punch := 0.0            # рывок камеры от удара, затухает сам
var brain := ""             # как Лукьян дерётся сам: "", "hit", "slide", "balls"
var zone := INF             # дальше этого от лавки врагов не ищет: держится в кадре
var pair := false           # камера держит в кадре и героя, и Короля
var dark_cap := 0.0         # сценка сама темнит ночь — не темнее этого (0 — не трогать)
var _cam_x := 0.0
var _house_hp := -1
var _slow_left := 0.0
var _held := ""             # какая клавиша хода сейчас зажата
var _tap_wait := 0.0
var _slid: Array = []       # под кого уже проскользнул

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	_go.call_deferred()

func _go() -> void:
	var tree := get_tree()
	seed(int(opt.get("seed", "1")))  # тот же случай — тот же дубль: бомбы падают туда же
	Lang._apply(opt.get("lang", "ru"))
	# музыку кладёт монтаж (tools/trailer/cut.py): в плане только звуки и шум леса
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Музыка"), true)
	var shot: String = opt.get("shot", "house")
	if shot == "titles":
		await _titles()
		tree.quit()
		return
	if shot == "end":
		await _end_card()
		return
	var intro := shot == "intro"
	Global.intro_seen = not intro
	# с 4-го дня у лавки растут грибницы: бой в их тумане зелёный и вязкий. Дом — с 4-го, Король — с 7-го
	Tuning.from_day = {"intro": 1, "fight": 3, "grow": 3, "siege": 3, "king": 8}.get(shot, 5)
	Tuning.immortal = true
	var scene: Node = load("res://game.tscn").instantiate()
	scene.show_story = intro      # заставка — это и есть история
	scene.shuffle_houses = false
	tree.root.add_child(scene)
	tree.current_scene = scene
	g = scene
	await tree.process_frame
	await tree.process_frame
	hero = g.player
	house = g.get_node("House/MonsterHouse")
	g.timer.paused = true        # сутки стоят
	for layer in ["UI", "UI/HUD", "House/Shop/Progress"]:  # счётчики, подсказки, здоровье лавки
		g.get_node(layer).visible = false
	house.damage_text.modulate.a = 0.0  # здоровье дома цифрами
	var hud = g.get_node("UI/HUD")
	hud.diamond_count = 60       # на шары
	hud.skill_count = 60         # на лазер
	print("окно ", get_tree().root.size, " план ", shot)
	_dress()
	follow = hero
	_cam_x = hero.global_position.x
	if shot in SHOTS:
		call("_shot_" + shot)
	else:
		push_error("нет плана " + shot)
		tree.quit()

func _dress() -> void:
	cam = Camera2D.new()
	g.add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	shade = ColorRect.new()
	shade.color = Color.BLACK
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _night() -> void:
	g.set_night(true, 0.05)
	events.push_front([0.1, func(): g.light.energy = NIGHT])

func _day() -> void:
	g.set_night(false, 0.05)

# Начало и конец плана: из темноты и в темноту, потом выход
func _length(seconds: float) -> void:
	track_dark = [[0.0, 1.0], [0.6, 0.0], [seconds - 0.7, 0.0], [seconds, 1.0]]
	events.append([seconds + 0.2, func(): get_tree().quit()])

# ─── Планы ───────────────────────────────────────────────────────────────────

# Ночь. Камера смотрит в небо: облака, луна — и опускается к лавке. У краёв загораются глаза скелетов
func _shot_open() -> void:
	_night()
	_place(SHOP_X + 70.0, -1)
	_length(8.0)
	track_x = [[0.0, SHOP_X + 60.0], [8.0, SHOP_X + 40.0]]
	track_zoom = [[0.0, 0.95], [2.0, 0.95], [6.0, 1.6], [8.0, 1.75]]
	track_bottom = [[0.0, 380.0], [2.0, 380.0], [6.0, BOTTOM], [8.0, BOTTOM]]
	events.append_array([
		[3.0, func():
			for x in [-640.0, -780.0, 640.0, 790.0]:
				_skeleton(x, 45)],
		[5.5, func(): _face(1)],
	])

# Заставка целиком, без полос и титров: изба, сумерки, туман, скелеты, лавка. Режется при монтаже
func _shot_intro() -> void:
	track_dark = [[0.0, 0.0]]
	track_zoom = [[0.0, 1.5]]
	lead = 90.0
	dark_cap = NIGHT
	while g.cutscene == null:
		await get_tree().process_frame
	var scene = g.cutscene
	for bar in [scene._top, scene._bottom]:  # в нижней полосе титр, в верхней подсказка
		bar.visible = false
	scene.finished.connect(func(): events.append([frame / FPS + 1.0, func(): get_tree().quit()]))

# День у лавки. Серия по скелетам, подкат сквозь скелета, веер шаров, гриб без шляпки
func _shot_fight() -> void:
	_day()
	_place(SHOP_X + 260.0, 1)
	_length(15.0)
	track_zoom = [[0.0, 1.6], [5.5, 1.6], [6.5, 1.35], [11.0, 1.35], [12.0, 1.55], [15.0, 1.7]]
	lead = 110.0
	hero.extra_balls = 5          # большая корзина: веер из шести шаров
	_hide_mushrooms()
	events.append_array([
		[0.2, func():
			for gap in [520.0, 700.0, 880.0]:
				_skeleton(hero.global_position.x + gap, 110)
			brain = "hit"],
		[5.6, func():
			for gap in [520.0, 660.0]:
				_skeleton(hero.global_position.x + gap, 120)
			brain = "slide"],
		[8.6, func():
			for gap in [-420.0, -520.0, -640.0, -760.0]:
				_skeleton(hero.global_position.x + gap, 90)
			brain = ""],
		[9.6, func(): brain = "balls"],
		[11.2, func(): _mushroom(hero.global_position.x + 330.0); brain = "hit"],
	])

# Лавка хорошеет: шесть видов один за другим, каждый в облаке пыли
func _shot_grow() -> void:
	_day()
	_place(SHOP_X - 230.0, 1)
	_length(6.6)
	track_x = [[0.0, SHOP_X + 10.0]]
	track_zoom = [[0.0, 1.45], [6.6, 1.65]]
	var shop = Signals.shop
	shop.visual.set_level(0)
	for i in range(1, 6):
		events.append([0.4 + i * 0.85, func():
			shop.visual.set_level(i)
			shop.visual.celebrate()
			punch = 0.05])

# Ночная осада: скелеты с двух сторон, лавка краснеет, Лукьян бьётся, потом лазер
func _shot_siege() -> void:
	_night()
	_place(SHOP_X + 120.0, 1)
	_length(12.5)
	track_x = [[0.0, SHOP_X], [7.0, SHOP_X + 40.0], [8.0, SHOP_X], [12.5, SHOP_X]]
	track_zoom = [[0.0, 1.5], [6.6, 1.25], [7.6, 1.45], [8.4, 0.95], [12.5, 1.05]]
	hero.unlock_laser()
	Global.ensure_key("laser", KEY_E)
	_hide_mushrooms()
	zone = 260.0
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		_skeleton(SHOP_X + side * (520.0 + i * 70.0), 110)
	events.append_array([
		[0.8, func(): brain = "hit"],
		[6.6, func():                                         # отбился, отошёл к лавке — и лазер
			brain = ""
			await _run_to(SHOP_X + 60.0, 1)
			while hero.state != hero.MOVE:
				await get_tree().process_frame
			_tap("laser")
			await _wait(1.3)
			punch = 0.12],
	])

# Герой у лавки → камера скользит через лес к дому монстров → удары по дереву с сердцем
func _shot_house() -> void:
	_night()
	house.heart_found = true      # дерево уже оживает от ударов
	_place(SHOP_X + 70.0, -1)
	track_dark = [[0.0, 1.0], [0.7, 0.0], [15.4, 0.0], [16.2, 1.0]]
	# наезд на героя, скольжение с отъездом, у дома снова ближе
	track_x = [[0.0, SHOP_X + 40.0], [3.0, SHOP_X + 55.0], [6.0, TREE_X + 170.0], [11.0, TREE_X + 120.0], [15.8, TREE_X + 230.0]]
	track_zoom = [[0.0, 1.75], [3.0, 2.15], [4.4, 0.85], [6.0, 1.45], [11.0, 1.5], [15.8, 1.1]]
	events.append_array([
		[1.6, func(): _face(-1)],                             # оглянулся в сторону чащи
		[4.2, func(): _place(TREE_X + 100.0, -1)],             # пока камера в лесу, герой уже у дерева
		[4.5, func(): _combo()],                               # и уже бьёт: камера приезжает не к стоящему
		[5.5, func(): _combo()],
		[6.6, func(): _combo()],
		[8.2, func(): house._launch_volley()],                 # дом отвечает бомбами
		[9.2, func(): _combo()],
		[9.75, func(): _slow(0.35, 0.9)],                      # третий удар — замедленно
		[11.4, func():                                         # взрывом отбросило — бегом обратно к дереву и добить
			await _run_to(TREE_X + 100.0, -1)
			_combo()],
		[16.4, func(): get_tree().quit()],
	])

# Король: выходит, прыгает — встаёт свита, топот и газ, чих с паучками. Пал — и рвётся войско
func _shot_king() -> void:
	_night()
	_place(1650.0, 1)             # между грибницами у 830 и 3100: без тумана
	_hide_mushrooms()
	_length(15.0)
	track_zoom = [[0.0, 1.7], [1.2, 1.7], [2.4, 1.15], [9.5, 1.15], [10.6, 1.35], [12.0, 1.0], [15.0, 1.0]]
	lead = 120.0
	events.append_array([
		[0.8, func():
			g.call_king()
			g.king.global_position.x = hero.global_position.x + 560.0
			pair = true],
		[2.0, func(): g.king._summon_left = 0.0],              # прыжок — и из могил встаёт свита
		[4.6, func(): brain = "hit"],
		[6.4, func(): g.king._stomp_left = -100.0],            # топнет, как только герой рядом
		[8.6, func(): g.king._sneeze_left = 0.0],
		[10.4, func():
			brain = ""
			_slow(0.4, 1.0)
			g.king.take_damage(g.king.health + 1)
			punch = 0.12],
		[11.6, func(): brain = "hit"],
	])

# Обложка (tools/trailer/cover.py): Король встаёт в столбах света, вокруг поднимается войско.
# Камера крупно, Лукьян машет палкой в пустоту — цифр урона в кадре нет. Снимки — в out
func _shot_cover() -> void:
	_night()
	_place(1650.0, 1)
	_hide_mushrooms()
	track_zoom = [[0.0, 2.8]]
	pair = true
	events.append_array([
		[0.3, func():
			g.call_king()
			g.king.global_position.x = hero.global_position.x + 230.0],
		[0.9, func(): g.king._summon_left = 0.0],
		[6.0, func(): get_tree().quit()],
	])
	for t in [1.5, 2.3, 3.1, 3.9, 4.7]:
		events.append([t, func(): _tap("atack")])
	for i in 45:
		events.append([1.0 + i * 0.1, func(): _snap(i)])

func _snap(i: int) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/cover_%02d.png" % [opt.out, i])

# ─── Титры и последний кадр ──────────────────────────────────────────────────

# Каждый титр — картинка 1920×1080 с прозрачным фоном: резные буквы на доске, как в меню игры
func _titles() -> void:
	var english: bool = opt.get("lang", "ru") == "en"
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(1.5, 1.5))  # игра нарисована под 1280×720; холст есть только после add_child
	for title in TITLES:
		var label := _board(view, title[2] if english else title[1], 54)
		for i in 3:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s_%s.png" % [opt.out, title[0], opt.get("lang", "ru")])
		label.free()

# Доска с резной надписью посередине кадра 1280×720
func _board(parent: Node, text: String, letters: int) -> WoodLabel:
	var label := WoodLabel.new()
	label.letter_size = letters
	label.on_board = true
	label.tilt = -1.3
	label.max_width = 1040.0
	label.clip_text = true  # иначе длинный текст раздвигает рамку и доска уезжает вбок
	label.text = text
	label.position = Vector2(0, TITLE_Y - 360.0)
	label.size = Vector2(1280, 720)
	parent.add_child(label)
	return label

# Главное меню без кнопок: вывеска с фонарями, Лукьян и гриб, светлячки. Под вывеской — где найти игру
func _end_card() -> void:
	var tree := get_tree()
	var english: bool = opt.get("lang", "ru") == "en"
	var main: Node = load("res://UI/MainMenu/main.tscn").instantiate()  # не change_scene: она выгрузила бы и режиссёра
	tree.root.add_child(main)
	tree.current_scene = main
	await tree.process_frame
	var menu := main.get_node("CanvasLayer")
	for button in ["Start", "Load", "Settings", "Controls", "Training", "About", "Quit"]:
		menu.get_node(button).visible = false
	var store := WoodLabel.new()
	store.letter_size = 40
	store.on_board = true
	store.text = STORE[1] if english else STORE[0]
	menu.add_child(store)
	store.anchor_left = 0.5
	store.anchor_right = 0.5
	store.offset_left = -260.0
	store.offset_right = 260.0
	store.offset_top = 262.0
	store.offset_bottom = 352.0
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	shade = ColorRect.new()
	shade.color = Color.BLACK
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_property(shade, "color:a", 0.0, 0.8)
	tween.tween_interval(5.4)
	tween.tween_property(shade, "color:a", 1.0, 0.8)
	await tween.finished
	tree.quit()

# ─── Герой ───────────────────────────────────────────────────────────────────

func _place(x: float, side: int) -> void:
	hero.global_position.x = x
	hero.velocity = Vector2.ZERO
	_face(side)

func _face(side: int) -> void:
	hero.anim.flip_h = side < 0
	hero.flip_atack_collision.rotation_degrees = 0 if side > 0 else 180
	hero.dir = side

func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)

# Зажать ход в сторону side (0 — стоять)
func _hold(side: int, run := false) -> void:
	var key := "" if side == 0 else ("right" if side > 0 else "left")
	if key != _held:
		if _held != "":
			Input.action_release(_held)
		if key != "":
			Input.action_press(key)
		_held = key
	if run:
		Input.action_press("run")
	else:
		Input.action_release("run")

# Серия из трёх ударов: нажатия запоминаются, удары идут подряд
func _combo() -> void:
	for i in 3:
		_tap("atack")
		await _wait(0.22)

func _wait(seconds: float) -> void:
	var until := frame + roundi(seconds * FPS)
	while frame < until:
		await get_tree().process_frame

func _slow(scale: float, film_seconds: float) -> void:
	Engine.time_scale = scale
	_slow_left = film_seconds

# Бегом до места и повернуться лицом в сторону side. Не дольше трёх секунд
func _run_to(x: float, side: int) -> void:
	while hero.state != hero.MOVE:  # ещё летит или едет по траве
		await get_tree().process_frame
	var way := signf(x - hero.global_position.x)
	if absf(x - hero.global_position.x) > 8.0:
		var limit := frame + roundi(3.0 * FPS)
		_hold(int(way), true)
		while signf(x - hero.global_position.x) == way and frame < limit:
			await get_tree().process_frame
		_hold(0)
	await get_tree().process_frame
	_face(side)

# Сам: идёт к ближайшему врагу и бьёт, проскальзывает или бросает шары
func _think() -> void:
	if brain == "":
		return
	var foe := _nearest_foe()
	if foe == null:
		_hold(0)
		return
	var dx := foe.global_position.x - hero.global_position.x
	var side := 1 if dx > 0.0 else -1
	_tap_wait -= 1.0 / FPS
	match brain:
		"hit":
			# идёт навстречу — стоять и ждать: удар начнётся раньше, чем враг налетит
			var coming: bool = "velocity" in foe and signf(foe.velocity.x) == -side and absf(foe.velocity.x) > 10.0
			var reach := REACH + (35.0 if coming else 0.0)
			if absf(dx) > reach:
				if coming and absf(dx) < 340.0:
					_hold(0)
					if hero.state == hero.MOVE:
						_face(side)
				else:
					_hold(side, absf(dx) > 260.0)
			else:
				_hold(0)
				if hero.state == hero.MOVE:
					_face(side)
				if _tap_wait <= 0.0:
					_tap_wait = 0.13
					_tap("atack")
		"slide":
			_hold(side, true)
			if absf(dx) < 170.0 and hero.state == hero.MOVE and absf(hero.velocity.x) > 0.0 and not foe in _slid:
				_slid.append(foe)
				_tap("block")
		"balls":
			_hold(0)
			if hero.state == hero.MOVE:
				_face(side)
				_tap("super_atack")
				brain = ""

func _nearest_foe() -> Node2D:
	var best: Node2D = null
	var tree := get_tree()
	for foe in tree.get_nodes_in_group("skeletons") + tree.get_nodes_in_group("mushrooms") + tree.get_nodes_in_group("bosses"):
		var alive: bool = foe.visible and foe.process_mode != Node.PROCESS_MODE_DISABLED
		if alive and "alive" in foe:
			alive = foe.alive and not (foe.is_in_group("bosses") and brain == "slide")
		elif alive and foe.is_in_group("mushrooms"):
			alive = foe.state != 7  # State.DEATH в mushroom.gd
		if absf(foe.global_position.x - SHOP_X) > zone:
			alive = false
		if alive and (best == null or absf(foe.global_position.x - hero.global_position.x) < absf(best.global_position.x - hero.global_position.x)):
			best = foe
	return best

# ─── Враги ───────────────────────────────────────────────────────────────────

func _skeleton(x: float, speed: int) -> Node2D:
	var sk: Node2D = g.skeleton_scene.instantiate()
	sk.speed = speed
	sk.position = Vector2(x, g.floor_y)
	g.get_node("Mobs").add_child(sk)
	sk.get_node("Light").modulate.a = g._lights_alpha
	Global.sceleton_count += 1
	sk.died.connect(func(): punch = maxf(punch, 0.05))
	return sk

func _hide_mushrooms() -> void:
	for m in get_tree().get_nodes_in_group("mushrooms"):
		m.visible = false
		m.process_mode = Node.PROCESS_MODE_DISABLED

# Гриб рядом с героем, хилый: падает от одной серии, и шляпка слетает
func _mushroom(x: float) -> void:
	for m in get_tree().get_nodes_in_group("mushrooms"):
		m.visible = true
		m.process_mode = Node.PROCESS_MODE_INHERIT
		m.global_position.x = x
		m.patrol_origin = x
		m.get_node("Mob_health").set_max(55)
		m.get_node("Mob_health").reset()
		return

# ─── Камера ──────────────────────────────────────────────────────────────────

func _process(_delta: float) -> void:
	if cam == null:
		return
	var t := frame / FPS
	frame += 1
	var due := events.filter(func(e): return e[0] <= t)  # события записаны не по порядку
	if not due.is_empty():
		events = events.filter(func(e): return e[0] > t)
		due.sort_custom(func(a, b): return a[0] < b[0])
		for e in due:
			e[1].call()
	if _slow_left > 0.0:
		_slow_left -= 1.0 / FPS
		if _slow_left <= 0.0:
			Engine.time_scale = 1.0
	_think()
	# удар по дереву — камера дёргается навстречу
	if house and is_instance_valid(house):
		if _house_hp >= 0 and house.current_health < _house_hp:
			punch = 0.09
		_house_hp = house.current_health
	punch *= exp(-9.0 / FPS)
	var zoom := _at(track_zoom, t, 1.0) * (1.0 + punch)
	if dark_cap > 0.0 and g.light.energy > dark_cap:
		g.light.energy = dark_cap
	if track_x.is_empty() and is_instance_valid(follow):
		var aim := follow.global_position.x + lead * (-1.0 if hero.anim.flip_h else 1.0)
		if pair and is_instance_valid(g.king) and g.king.alive:
			aim = (hero.global_position.x + g.king.global_position.x) / 2.0
		if absf(aim - _cam_x) > 900.0:
			_cam_x = aim  # сценка перенесла героя — камера сразу с ним
		_cam_x = lerpf(_cam_x, aim, 1.0 - exp(-3.0 / FPS))
	else:
		_cam_x = _at(track_x, t, _cam_x)
	Juice.view_drop = 0.0  # сценки опускают взгляд под свои полосы, а полос нет
	cam.zoom = Vector2(zoom, zoom)
	cam.position = Vector2(_cam_x, _at(track_bottom, t, BOTTOM) - 360.0 / zoom)
	shade.color.a = _at(track_dark, t, 0.0)

# Плавно от ключа к ключу: разгон и торможение
func _at(track: Array, t: float, empty: float) -> float:
	if track.is_empty():
		return empty
	if t <= track[0][0]:
		return track[0][1]
	for i in range(1, track.size()):
		if t <= track[i][0]:
			var k: float = (t - track[i - 1][0]) / (track[i][0] - track[i - 1][0])
			k = k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
			return lerpf(track[i - 1][1], track[i][1], k)
	return track[-1][1]
