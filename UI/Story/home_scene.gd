class_name HomeScene
extends Cutscene
## Возвращение домой. Рассвет, Лукьян идёт через лес, открывается поляна с домом. Монеты из корзины летят в крышу,
## по дому снизу вверх ползёт дымка — и он уже другой. Облачко бежит вдоль забора, и забор тоже новый. Потом Лукьян дома за столом (izba.gd).
## Есть куда идти дальше — мимо окна проходит лавка, и он бежит за ней сразу на следующий уровень. Уровни кончились — кнопки.
## Тексты — Story.HOME_SCENE, картинки рисует tools/home/home_generator.py, координаты — точки кадра 1280×720.
## Попробовать: открыть home.tscn, справа в After Level поставить 1 или 2 и нажать F6.

const ART := "res://Assets/Story/Home/%s.png"
const MENU := "res://UI/MainMenu/main.tscn"
const PLAYER := preload("res://Player/player.tscn")
const COIN := preload("res://Assets/World/CollectNew/coin.png")
const PINE := "res://Assets/World/Props/Чаща/сосна_%d.png"
const FOOT := [139.0, 167.0, 119.0, 125.0]   # ширина комля на картинке каждой сосны: трава должна закрыть его весь

const LIFT := 74.0               # кадр поднят: снизу чёрная полоса
const GROUND := 600.0            # земля под домом
const WAY := 628.0               # тропинка: здесь подошвы героя
const HOUSE := 720.0             # середина дома
const ROOF := Vector2(720, 410)  # сюда падают монеты
const WELL := Vector2(964, 646)
const PERCH := Vector2(1120, 653)  # петушок на жерди; новый забор выше
const PERCH_NEW := Vector2(1120, 640)
const SMOKE := [Vector2(808, 378), Vector2(807, 328), Vector2(811, 246)]  # трубы домов
const SHAPES := [[205, 125, 250, 345], [205, 125, 250, 345], [226, 158, 306, 385]]  # полширины, высота стен, конёк, докуда ползёт дымка
const HENS_FROM := 2             # с какого дома у петушка есть подружки
const HENS := [[0, 704.0, 560.0, 860.0, 720.0], [1, 706.0, 760.0, 1080.0, 1000.0]]  # какая, где земля, где гуляет, куда отбежит
const FROM := -800.0             # откуда идёт герой
const STOP := 468.0
const CAMERA_FROM := -1300.0
const PACE := 128.0
const SLOW := [0.12, 0.25, 0.45] # пригорки: чем дальше, тем медленнее едут
const CLOUDS := [[190, 196, 1.1], [600, 172, 0.8], [1060, 214, 1.2], [400, 262, 0.65], [860, 280, 0.6], [-330, 210, 1.0], [1560, 240, 0.9], [1800, 160, 1.1], [-120, 90, 0.8], [900, 60, 1.0]]
const NEAR := [-3420, -3060, -2680, -2300, -1900, -1560, -1240, -820, -420, -60]  # стволы у самой камеры
# Забор по кругу от калитки: ближняя левая сторона, передняя, правая, задняя, дальняя левая
const RING := [[Vector2(308.8, 650.8), Vector2(262, 694)], [Vector2(262, 694), Vector2(1214, 694)], [Vector2(1214, 694), Vector2(1112, 574)],
	[Vector2(1112, 574), Vector2(392, 574)], [Vector2(392, 574), Vector2(353, 610)]]
const HEN_AT := [0.27, 0.4]      # где на пути облачка они выскакивают
const COINS := 24               # столько монет вылетает из корзины. Это условность: золото не считаем
const DOOR := Vector2(694, 606)  # куда идёт после превращения
const TURN := 560.0              # здесь тропинка сворачивает к двери
const CLIMB := 3.2               # за сколько дымка поднимается по дому
const STRAW := Color(2.4, 2.1, 1.3)
const RUN := 4.6                 # за сколько облачко его обегает
const FLOCK := Vector2(62, -2.4) # куда и как быстро летит стая
const FEATHERS := [Color(0.17, 0.42, 0.35), Color(0.91, 0.6, 0.2), Color(0.66, 0.26, 0.12)]

# Печатает home_generator.py: левый верхний угол и во сколько раз картинка крупнее. Деревья: место, земля, какая сосна, рост
const SPOTS := {
	"sky": [0, -170, 1],
	"sun": [430, -201.3, 0.75],
	"cloud": [-122.7, -16, 1.5],
	"hill_0": [-900, 320, 1.2],
	"hill_1": [-1140, 320, 1.2],
	"hill_2": [-1500, 320, 1.15],
	"meadow_0": [-2600, 535, 1.5],
	"meadow_1": [-250, 535, 1.5],
	"tuft_0": [-82, -26.7, 1.5],
	"tuft_1": [-84.7, -32, 1.5],
	"tuft_2": [-84.7, -26, 1.5],
	"shroom_0": [-13.7, -20.3, 3],
	"shroom_1": [-14.7, -20.3, 3],
	"near_0": [-88, -974, 0.5],
	"near_1": [-126, -982, 0.5],
	"near_2": [-120, -976, 0.5],
	"near_3": [-126, -978, 0.5],
	"house_0": [-197, -228, 2],
	"house_1": [-232.5, -313, 2],
	"hay": [-81, -123.5, 2],
	"sunflowers": [-21.5, -104.5, 2],
	"well_0": [-83.5, -142, 2],
	"well_1": [-88, -166, 2],
	"house_2": [-247.5, -371, 2],
	"well_2": [-89, -177.5, 2],
	"fence_0_0": [250.7, 598.7, 1.5],
	"fence_0_1": [244, 626.7, 1.5],
	"fence_0_2": [1098, 527.3, 1.5],
	"fence_0_3": [374, 522.7, 1.5],
	"fence_0_4": [342.7, 530.7, 1.5],
	"fence_1_0": [246.7, 580.7, 1.5],
	"fence_1_1": [244, 616.7, 1.5],
	"fence_1_2": [1093.3, 516, 1.5],
	"fence_1_3": [377.3, 516, 1.5],
	"fence_1_4": [337.3, 516, 1.5],
	"fence_2_0": [248, 574.7, 1.5],
	"fence_2_1": [248, 610.7, 1.5],
	"fence_2_2": [1100.7, 511.3, 1.5],
	"fence_2_3": [380.7, 511.3, 1.5],
	"fence_2_4": [340.7, 511.3, 1.5],
	"hen_0_body": [-33.5, -50.5, 2],
	"hen_0_head": [-1.5, -61.5, 2],
	"hen_1_body": [-33.5, -50.5, 2],
	"hen_1_head": [-1.5, -61.5, 2],
	"hen_leg": [-6, -18, 2],
	"rooster_0": [-53.5, -81, 2],
	"rooster_1": [-53.5, -81, 2],
	"rooster_2": [-59.5, -84, 2],
	"rooster_3": [-59.5, -84, 2],
	"puff": [-32, -32, 2],
	"puff_soft": [-32, -32, 1.5],
	"curl": [-32, -32, 2],
	"plank": [-26, -10, 2],
	"splinter": [-20, -8, 2],
	"star": [-16, -16, 2],
	"feather": [-8, -12, 3],
}
const TREES := [[-1801, 576, 1, 567], [-782, 576, 4, 430], [-1744, 577, 1, 564], [-1095, 577, 1, 525], [1817, 578, 4, 445], [1723, 578, 4, 491], [-1480, 579, 4, 563], [1594, 579, 2, 455], [-550, 579, 4, 508], [-1431, 580, 4, 599], [-1290, 581, 2, 575], [-1570, 582, 1, 510], [-242, 583, 4, 482], [-611, 583, 1, 465], [-2134, 584, 1, 481], [1978, 584, 1, 495], [-1207, 584, 4, 575], [-1045, 584, 4, 461], [-663, 585, 3, 502], [-383, 586, 2, 626], [-817, 586, 4, 511], [-2422, 587, 1, 566], [-1520, 587, 4, 494], [-2028, 588, 1, 513], [-991, 589, 2, 445], [1520, 589, 1, 445], [-41, 589, 3, 459], [-284, 589, 3, 440], [-2231, 589, 1, 544], [-1382, 590, 2, 595], [-864, 591, 3, 506], [-1839, 591, 3, 513], [-341, 591, 4, 599], [-2267, 593, 3, 633], [-746, 593, 2, 550], [-1900, 593, 2, 468], [-951, 595, 1, 455], [-495, 595, 2, 515], [-2538, 595, 4, 528], [-2310, 596, 2, 443], [-1945, 596, 1, 556], [-1607, 596, 3, 554], [-2173, 597, 3, 601], [-1994, 597, 1, 596], [-2475, 599, 4, 536], [-903, 600, 2, 501], [141, 600, 2, 615], [-1661, 601, 4, 484], [-2079, 601, 2, 483], [-154, 601, 2, 636], [64, 603, 4, 435], [-1347, 603, 4, 444], [-1154, 604, 1, 462], [-1707, 604, 2, 458], [-431, 604, 1, 615], [-2369, 605, 3, 443], [-702, 605, 1, 467], [-1242, 605, 4, 559]]

# Кусты, валуны и пни — те же, что в лесу первого уровня: картинка, место, земля, размер
const BRUSH := "res://Assets/World/Props/Передний_план/%s.png"
const BRUSH_BACK := [["куст_3", -2400, 606, 0.6], ["валун_1", -2125, 610, 0.55], ["куст_2", -2035, 606, 0.65], ["валун_3", -1755, 609, 0.55], ["куст_1", -1640, 607, 0.6],
	["пень_1", -1460, 610, 0.5], ["куст_4", -1385, 608, 0.7], ["куст_3", -1100, 607, 0.55], ["валун_2", -1015, 611, 0.65], ["куст_2", -785, 608, 0.65], ["валун_3", -565, 610, 0.5],
	["куст_4", -500, 607, 0.65], ["куст_1", -225, 607, 0.6], ["валун_2", -165, 611, 0.55], ["пень_3", 5, 610, 0.45], ["куст_2", 105, 607, 0.55], ["куст_1", 325, 600, 0.6], ["куст_4", 1235, 612, 0.7], ["куст_3", 1560, 604, 0.6], ["валун_1", 1690, 606, 0.55], ["куст_1", 1870, 604, 0.6]]
const BRUSH_FRONT := [["куст_1", -2330, 726, 0.75], ["валун_3", -2090, 722, 0.75], ["куст_3", -1790, 728, 0.7], ["валун_2", -1690, 720, 0.8], ["пень_2", -1490, 726, 0.6], ["куст_2", -1290, 726, 0.85],
	["валун_1", -1060, 722, 0.85], ["куст_3", -790, 728, 0.7], ["валун_2", -690, 720, 0.8], ["куст_4", -480, 722, 0.9], ["валун_3", -290, 724, 0.7], ["куст_1", -90, 728, 0.7],
	["куст_3", 205, 724, 0.6], ["валун_2", 292, 722, 0.55], ["куст_1", 1262, 726, 0.7]]   # эти — у забора
const MUSHROOMS := [[-2260, 0, 0.9], [-2243, 0, 0.6], [-1840, 1, 0.8], [-1540, 0, 0.75], [-1200, 0, 0.85], [-1180, 0, 0.55], [-860, 1, 1.0], [-640, 0, 0.75], [-330, 0, 1.05], [-310, 0, 0.65], [-90, 1, 0.85]]

@export_range(1, 2) var after_level: int = 1   ## Только для F6: после какого уровня он идёт домой

var _home: int = 0               # какой дом сейчас стоит
var _world := Node2D.new()       # вся картина
var _yard := Node2D.new()        # то, что едет вместе с землёй
var _hills: Array[Node2D] = []
var _trunks := Node2D.new()
var _camera: float = 0.0
var _time: float = 0.0
var _birds := Node2D.new()       # стая летит через всё небо к солнцу
var _geese: Array[Texture2D] = []
var _flown: float = 0.0          # сколько уже пролетела

var _house := Node2D.new()
var _well := Node2D.new()
var _smoke: CPUParticles2D
var _fences := [[], []]          # [старый, новый], в каждом пять сторон
var _fence_part: Array[Node2D] = []  # куда их вешать: дальние стороны за домом, ближние перед ним
var _done: float = 0.0           # какая доля забора уже новая
var _rooster := Node2D.new()
var _hens := Node2D.new()
var _pose: int = 0               # петушок: стоит, кукарекает, два взмаха крыльями
var _flying: bool = false
var _back_dust := HomeDust.new() # пыль у дома и у дальнего забора
var _front_dust := HomeDust.new()

var _hero := Node2D.new()
var _body: CharacterBody2D
var _rig: HeroRig
var _walk_to: float = FROM
var _fright: float = 0.0         # отскочил от испуга: чёрточки над головой
var _puffed: float = 0.0         # когда вылетит следующий клуб
var _spot: float = 0.0           # и где: доля ширины дома
var _coins: Array = []           # летящие монеты: [возраст, сдвиг]
var _purse := Node2D.new()
var _act: Tween                  # что сейчас меняется: дом или забор
var _noise: AudioStreamPlayer
var _forest: ForestVoices
var _honk: AudioStreamPlayer     # гуси перекликаются
var _face: HeroFace
var _stare := Vector2.INF        # за чем герой следит глазами: точка двора
var _asking: bool = false        # ждём, что выберет игрок
signal _picked(answer: int)

func _ready() -> void:
	super._ready()
	if Home.passed == 0:
		Home.passed = after_level
	_home = Home.old_house()
	_build()
	add_child(_world)
	move_child(_world, 0)
	_shade()
	get_viewport().size_changed.connect(_fit)
	_camera = _camera_from()
	_fit()
	_play()

# ─── Сценка ──────────────────────────────────────────────────────────────────

func _play() -> void:
	_black.color.a = 1.0
	Sounds.music("")             # музыки тут нет: слышны лес, шаги и двор
	Sounds.ambient("")
	_forest = forest()
	_forest.sang.connect(_on_bird)
	_feel("tired")
	_walk_to = STOP
	fade(0.0, 1.6)
	await _yard_scene()
	if skipped and _goes_on():
		Places.start(get_tree(), Home.passed)
		return
	skipped = false
	clear_caption()
	_forest.hush(0.0, 0.9)
	await fade(1.0, 0.9)
	_finish()
	_world.hide()
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	Sounds.ui("Дверь_закрылась")
	await get_tree().create_timer(0.6).timeout
	await _at_table()

func _yard_scene() -> void:
	# 1. Рассвет, лес уезжает назад
	if not await hold(0.8):
		return
	say(Story.HOME_SCENE[0])
	if not await hold(4.2):
		return
	clear_caption()
	_crow()
	var left := (STOP - _hero.position.x) / PACE
	if left > 0.0 and not await hold(left + 0.2):
		return
	if _hero.position.x < STOP - 1.0:   # поторопили: сразу во двор
		await fade(1.0, 0.25)
		_hero.position.x = STOP
		_camera = 0.0
		await fade(0.0, 0.3)
	# 2. Смотрит на дом
	_feel("wistful")
	say(Story.HOME_SCENE[1])
	if not await hold(2.4):
		return
	clear_caption()
	# 3. Всё заработанное уходит в дом, и дом меняется
	if _home < Home.house():
		_feel("follow")
		_stare = ROOF
		for i in COINS:
			_coins.append([-i * 0.1, randf_range(-26.0, 26.0)])
		if not await hold(COINS * 0.1 + 1.0):
			return
		_coins.clear()
		if not await _rebuild():
			return
		await _close_up()
		if skipped:
			return
		_feel("joy")             # прыгает от радости
	# 4. Налюбовался — и к двери
	_crow()
	say(Story.HOME_SCENE[2])
	if not await hold(1.7):
		return
	_feel("glad")
	_walk_to = DOOR.x
	await hold((DOOR.x - _hero.position.x) / PACE - 0.5)   # темнеет, когда он уже у порога

# Лицо крупно, в глазах — новый дом. Закрывает собой двор, но лежит под чёрными полосами
func _close_up() -> void:
	var shot := HomeShot.new()
	shot.level = _home
	add_child(shot)
	move_child(shot, 2)
	await shot.play(self)
	shot.queue_free()

func _feel(mood: String) -> void:
	_stare = Vector2.INF
	_face.express(mood)

# Запела птица: пока идёт лесом, поднимает голову и слушает
func _on_bird() -> void:
	if _face.mood != "tired":
		return
	_face.express("listen")
	await get_tree().create_timer(2.4).timeout
	if _face.mood == "listen":
		_face.express("tired")

# Дымка поднимается по дому снизу вверх: под ней дом уже новый. Потом облачко обегает забор
func _rebuild() -> bool:
	_forest.birds = false        # от грохота притихли
	_forest.hush(0.4)
	_feel("scared")
	_noise = _once("Стройка")
	Sounds.ui("Гул_удара")
	_jump_back()
	_picture("house_%d" % (_home + 1), _house)
	_climb(0.0)
	_act = create_tween()
	_act.tween_method(_climb, 0.0, 1.0, CLIMB).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await hold(CLIMB + 0.1):
		return false
	_finish()
	_put_house(_home + 1)
	_bounce(_house, 0.05)
	for i in 12:   # напоследок с конька сыплются звёздочки
		var angle := randf_range(-2.8, -0.35)
		_back_dust.bit("star", Vector2(HOUSE, GROUND - 270.0), Vector2(cos(angle), sin(angle)) * randf_range(180.0, 380.0), randf_range(0.7, 1.1))
	if not await hold(0.9):
		return false
	_done = 0.0
	_show_fence()
	_feel("follow")
	_noise = _once("Молоточки")
	_act = create_tween()
	_act.tween_method(_run_round, 0.0, 1.0, RUN)
	if not await hold(RUN + 0.3):
		return false
	_finish()
	_set_home(_home + 1)
	_forest.hush(1.0)
	_forest.birds = true
	_forest.next_in = 0.6
	return true

func _finish() -> void:
	if _act:
		_act.kill()
	if is_instance_valid(_noise):
		_noise.queue_free()

## Всё сразу: дом, колодец и забор этой ступени
func _set_home(level: int) -> void:
	_finish()
	_home = level
	_done = 0.0
	_put_house(level)
	_put_well(level)
	_fill_fence()
	_show_fence()
	_flying = false
	_pose = 0
	_rooster.position = PERCH if level == 0 else PERCH_NEW
	for i in HENS.size():
		_let_hen(i, randf_range(HENS[i][2], HENS[i][3]))

# k — докуда поднялась дымка: 0 — у земли, 1 — над коньком
func _climb(k: float) -> void:
	var line := lerpf(GROUND + 8.0, GROUND - SHAPES[_home + 1][3], k)
	if k > 0.12:                     # опомнился: глаза ползут вверх за дымкой
		_face.express("awe")
		_stare = Vector2(HOUSE - 60.0, line - 30.0)
	_slice(_house.get_child(0), line - GROUND, true)
	_slice(_house.get_child(1), line - GROUND, false)
	_smoke.emitting = false          # печь на это время притушили
	var wide := _half_width(GROUND - line)
	_puffed = maxf(_puffed, _time - 0.1)
	while _puffed < _time:
		_puffed += 4.4 / (wide + 60.0)   # чем шире дом, тем чаще клубы
		_spot = fposmod(_spot + 0.618, 1.0)   # ложатся ровно по всей ширине, без просветов
		var x := HOUSE + lerpf(-wide, wide, _spot) + randf_range(-8, 8)
		_back_dust.puff(Vector2(x, line + randf_range(-20, 6)), randf_range(17.0, 31.0), randf_range(0.5, 0.85), Vector2(randf_range(-14, 14), -randf_range(10, 46)))
		if randf() < 0.2:   # доски, щепки и солома отлетают в стороны
			var side := signf(x - HOUSE)
			var art: String = ["plank", "splinter", "splinter", "star"].pick_random()
			var straw := art == "splinter" and k > 0.3
			_back_dust.bit(art, Vector2(x, line - 12.0), Vector2(side * randf_range(90, 340), -randf_range(120, 400)), randf_range(0.7, 1.1), STRAW if straw else Color.WHITE)

# Насколько дом широк на этой высоте: стены, свес крыши, потом к коньку уже
func _half_width(height: float) -> float:
	var shape: Array = SHAPES[_home + 1]
	return shape[0] if height < shape[1] else lerpf(shape[0] - 5.0, 34.0, clampf((height - shape[1]) / (shape[2] - shape[1]), 0.0, 1.0))

# Оставляет от дома то, что выше черты (или ниже). Черта — от земли, вверх минус
func _slice(part: Sprite2D, line: float, above: bool) -> void:
	var corner: Vector2 = part.get_meta("home")
	var size := part.texture.get_size()
	var at := clampf((line - corner.y) / part.scale.y, 0.0, size.y)
	part.region_enabled = true
	part.visible = at > 0.0 if above else at < size.y
	part.region_rect = Rect2(0, 0, size.x, at) if above else Rect2(0, at, size.x, size.y - at)
	part.position = corner if above else corner + Vector2(0, at * part.scale.y)

# Отскочил, как от удара, и приземлился
func _jump_back() -> void:
	_walk_to = _hero.position.x
	_fright = 1.0
	_body.get_node("AnimationPlayer").play("Fall")
	var from := _hero.position.x
	var hop := create_tween()
	hop.tween_method(func(k: float):
		_hero.position.x = from - 68.0 * k
		_walk_to = _hero.position.x
		_body.position.y = -33.0 - 34.0 * sin(k * PI)
		_body.rotation = -0.33 * sin(k * PI), 0.0, 1.0, 0.45)
	hop.tween_callback(func():
		_body.rotation = 0.0   # ровно ноль: синус оставляет крошку, и герой потом не шагал
		_body.get_node("AnimationPlayer").play("Idle")
		_front_dust.puff(Vector2(_hero.position.x + 20.0, WAY - 3.0), 11.0, 0.5)
		_front_dust.puff(Vector2(_hero.position.x - 22.0, WAY - 3.0), 9.0, 0.45)
		Sounds.ui("Шаг_земля"))
	hop.tween_property(self, "_fright", 0.0, 0.5)

# k — какую долю забора облачко уже обежало
func _run_round(k: float) -> void:
	var before := _done
	_done = k
	_show_fence()
	var at := _round(k)
	_stare = at
	var near := remap(at.y, 574.0, 694.0, 0.7, 1.05)
	var dust := _back_dust if at.y < WAY else _front_dust
	for i in int(k * 130.0) - int(before * 130.0):
		dust.puff(at + Vector2(randf_range(-10, 10), -randf_range(4.0, 58.0) * near), randf_range(18.0, 30.0) * near, randf_range(0.5, 0.8))
		if randf() < 0.3:
			dust.bit("splinter", at + Vector2(0, -45.0), Vector2(randf_range(-160, 160), randf_range(-330, -140)), 0.7)
	for spot in [[HEN_AT[0], _hen_out.bind(0)], [HEN_AT[1], _hen_out.bind(1)], [0.44, _renew_well], [0.51, _scare_rooster]]:
		if before < spot[0] and k >= spot[0]:
			spot[1].call()

# Из-под облачка с кудахтаньем выбегает новая курочка
func _hen_out(i: int) -> void:
	if _home + 1 < HENS_FROM or _hens.get_child_count() > i:
		return
	var at := _round(HEN_AT[i])
	for n in 6:
		_front_dust.bit("feather", at + Vector2(randf_range(-20, 20), -24.0), Vector2(randf_range(-150, 150), randf_range(-200, -60)), randf_range(1.0, 1.8), [Color(0.94, 0.9, 0.82), Color(0.45, 0.44, 0.48)][i], 90.0)
	_let_hen(i, at.x)
	if _hens.get_child_count() > i:
		_hens.get_child(i).scare(HENS[i][4])
	if i == 0:
		Sounds.ui("Петух_взлетел")

func _let_hen(i: int, x: float) -> void:
	if (_home if _done == 0.0 else _home + 1) < HENS_FROM or _hens.get_child_count() > i:
		return
	var hen := HomeHen.new()
	hen.kind = HENS[i][0]
	hen.position = Vector2(x, HENS[i][1])
	hen.from = HENS[i][2]
	hen.to = HENS[i][3]
	_hens.add_child(hen)

func _renew_well() -> void:
	for i in 14:
		_front_dust.puff(WELL + Vector2(randf_range(-62, 62), randf_range(-120, 6)), randf_range(22, 36), randf_range(0.6, 0.9))
	_put_well(_home + 1)
	_bounce(_well, 0.1)

# Облачко добежало до петушка: взлетел с криком и сел уже на новый забор
func _scare_rooster() -> void:
	Sounds.ui("Петух_взлетел")
	_flying = true
	var from := _rooster.position
	for i in 9:
		_front_dust.bit("feather", from + Vector2(randf_range(-24, 24), -40.0), Vector2(randf_range(-190, 190), randf_range(-260, -60)), randf_range(1.4, 2.4), FEATHERS.pick_random(), 90.0)
	var fly := create_tween()
	fly.tween_method(func(k: float):
		if _flying:
			_rooster.position = from.lerp(PERCH_NEW, k) + Vector2(-46.0 * sin(k * TAU), -150.0 * sin(k * PI)), 0.0, 1.0, 1.5)
	fly.tween_callback(func(): _flying = false; _pose = 0)

func _crow() -> void:
	if _flying:
		return
	_pose = 1
	Sounds.ui("Петух")
	var rest := create_tween()
	rest.tween_interval(2.1)
	rest.tween_callback(func(): if not _flying: _pose = 0)

# ─── За столом ───────────────────────────────────────────────────────────────

# Следующий уровень уже есть: его место в списке — сколько уровней пройдено
func _goes_on() -> bool:
	return Home.passed < Places.LIST.size()

# В новом доме. На ходиках столько часов, какой уровень впереди. Красная рубашка и скатерть — после второго
func _at_table() -> void:
	var izba := Izba.new()
	izba.hour = Home.passed + 1
	izba.dressed = Home.passed > 1
	izba.house = Home.house()
	add_child(izba)
	move_child(izba, 0)
	fade(0.0, 1.0)
	if _goes_on():
		await _run_after(izba)
		return
	await izba.rest(self, Story.HOME_THOUGHT)
	skipped = false
	_hint.hide()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bottom.add_child(row)
	var buttons := []
	for i in Story.HOME_BUTTONS.size():
		var button := Wood.button(row, Story.HOME_BUTTONS[i], 27, Vector2(250, 56))
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(func(): _picked.emit(i))
		buttons.append(button)
	buttons[0].grab_focus()
	_asking = true
	var answer: int = await _picked
	_asking = false
	row.queue_free()
	izba.hush(1.0)
	await fade(1.0, 1.0)
	izba.queue_free()
	if answer == 0:
		await to_be_continued()   # третьего уровня пока нет
	get_tree().change_scene_to_file(MENU)

# Отдохнуть не дали: за окном топает лавка. Вскочил — и следом, без вопросов
func _run_after(izba: Izba) -> void:
	await izba.rest(self, Story.REST_THOUGHT)
	if not skipped:
		await izba.startle(self)
	clear_caption()
	izba.hush(1.0)
	await fade(1.0, 0.7)
	for part in [["Шаги_изба", 0.9], ["Дверь_закрылась", 1.0]]:
		if skipped:
			break
		Sounds.ui(part[0])
		await hold(part[1])
	Places.start(get_tree(), Home.passed)

func _input(event: InputEvent) -> void:
	if not _asking:
		super._input(event)
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_picked.emit(1)

# ─── Движение ────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	_time += delta
	var gap := _walk_to - _hero.position.x
	var walking := absf(gap) > 1.0
	if _fright <= 0.0 or walking:
		_hero.position.x = move_toward(_hero.position.x, _walk_to, PACE * delta)
		_hero.position.y = lerpf(WAY, DOOR.y, smoothstep(TURN, DOOR.x, _hero.position.x))
		_rig.stroll = PACE if walking else 0.0
		var anim: AnimationPlayer = _body.get_node("AnimationPlayer")
		var wanted := "Walk" if walking else "Idle"
		if _body.rotation == 0.0 and anim.current_animation != wanted:
			anim.play(wanted)
	if _stare != Vector2.INF:
		_face.stare = (_stare - Vector2(_hero.position.x, WAY - 85.0)).normalized() * 0.95
	# камера едет за ним, пока дом не встанет на своё место
	var share := clampf((_hero.position.x - FROM) / (STOP - FROM), 0.0, 1.0)
	_camera = lerpf(_camera, _camera_from() * (1.0 - share), 1.0 - exp(-delta * 4.0))
	_place()
	_hero.queue_redraw()
	if share > 0.5:   # лес поредел: небо открылось
		_flown += delta
	_birds.queue_redraw()
	_hear_geese()
	# монеты
	var landed := false
	for coin in _coins:
		var before: float = coin[0]
		coin[0] += delta
		if before < 0.0 and coin[0] >= 0.0:
			Sounds.ui("Монета")
		if before < 0.75 and coin[0] >= 0.75:
			landed = true
	_coins = _coins.filter(func(coin): return coin[0] < 0.75)
	if landed:
		_bounce(_house, 0.035)
		_front_dust.bit("star", ROOF + Vector2(randf_range(-30, 30), 0), Vector2(randf_range(-150, 150), -190.0), 0.45)
	_purse.queue_redraw()
	# петушок
	if _flying:
		_pose = 2 + int(_time * 11.0) % 2
	for i in _rooster.get_child_count():
		_rooster.get_child(i).visible = i == _pose

func _camera_from() -> float:
	return CAMERA_FROM - Global.extra_view().x * 0.45   # на широком экране дом в начале ещё не виден

func _place() -> void:
	var x := roundf(_camera * 2.0) / 2.0
	_yard.position.x = -x
	for i in _hills.size():
		_hills[i].position.x = -x * SLOW[i]
	_trunks.position.x = 60.0 - x * 1.35

# Земля всегда у нижнего края, на широком экране двор посередине
func _fit() -> void:
	var extra := Global.extra_view()
	_world.position = Vector2(extra.x / 2.0, extra.y - LIFT)

func _bounce(what: Node2D, force: float) -> void:
	what.scale = Vector2(1.0 + force, 1.0 - force)
	create_tween().tween_property(what, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _once(sound: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	if Sounds.has(sound):
		player.stream = Sounds.stream(sound)
		player.volume_db = Sounds.db(sound)
		player.bus = "Звуки"
		player.play()
	return player

# ─── Забор ───────────────────────────────────────────────────────────────────

# Где сейчас облачко
func _round(k: float) -> Vector2:
	var left := k * _ring_length()
	for side in RING:
		var length: float = side[0].distance_to(side[1])
		if left <= length:
			return side[0].lerp(side[1], left / length)
		left -= length
	return RING[-1][1]

func _ring_length() -> float:
	return RING.reduce(func(sum, side): return sum + side[0].distance_to(side[1]), 0.0)

# Забор этого дома и следующего. Следующий не виден, пока не побежит облачко
func _fill_fence() -> void:
	for kind in 2:
		for part in _fences[kind]:
			part.queue_free()
		_fences[kind].clear()
		var level := mini(_home + kind, Home.LAST)
		for i in RING.size():
			_fences[kind].append(_picture("fence_%d_%d" % [level, i], _fence_part[i]))

# Где облачко пробежало, там забор уже новый. Сторона, на которой оно сейчас, разрезана как раз под ним
func _show_fence() -> void:
	var left := _done * _ring_length()
	for i in RING.size():
		var from: Vector2 = RING[i][0]
		var to: Vector2 = RING[i][1]
		var k := clampf(left / from.distance_to(to), 0.0, 1.0)
		left -= from.distance_to(to)
		var cut := lerpf(from.x, to.x, k)
		var ahead := to.x > from.x
		_cut(_fences[0][i], cut, not ahead, k <= 0.0, k >= 1.0)
		_cut(_fences[1][i], cut, ahead, k >= 1.0, k <= 0.0)

# Оставляет от картинки ту часть, что левее (или правее) этой точки
func _cut(part: Sprite2D, x: float, keep_left: bool, whole: bool, none: bool) -> void:
	part.visible = not none
	part.region_enabled = not whole
	var corner: Vector2 = part.get_meta("home")
	part.position = corner
	if whole or none:
		return
	var size := part.texture.get_size()
	var at := clampf((x - corner.x) / part.scale.x, 0.0, size.x)
	part.region_rect = Rect2(0, 0, at, size.y) if keep_left else Rect2(at, 0, size.x - at, size.y)
	if not keep_left:
		part.position.x += at * part.scale.x

# ─── Картина ─────────────────────────────────────────────────────────────────

func _build() -> void:
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sky := _picture("sky", _world)
	sky.position.x = -900.0
	sky.scale.x = 400.0
	_picture("sun", _world)
	for spot in CLOUDS:
		var cloud := _picture("cloud", _world)
		cloud.scale *= spot[2]
		cloud.position = Vector2(spot[0], spot[1]) + cloud.position * spot[2]
		create_tween().tween_property(cloud, "position:x", cloud.position.x + 60.0 * spot[2], 60.0)
	for i in 4:
		_geese.append(load(ART % ("goose_%d" % i)))
	_birds.draw.connect(_draw_birds)
	_world.add_child(_birds)
	for i in SLOW.size():
		var hill := Node2D.new()
		_picture("hill_%d" % i, hill)
		_world.add_child(hill)
		_hills.append(hill)
	_world.add_child(_yard)
	for i in 2:
		_picture("meadow_%d" % i, _yard)
	for tree in TREES:
		_plant(tree)
	for thing in BRUSH_BACK:
		_scatter(thing, Color(1.42, 1.42, 1.05))
	for spot in MUSHROOMS:
		var mushroom := Node2D.new()
		mushroom.position = Vector2(spot[0], 613)
		mushroom.scale = Vector2.ONE * spot[2]
		_yard.add_child(mushroom)
		_picture("shroom_%d" % spot[1], mushroom)
	var far := _group()
	_picture("hay", _yard, Vector2(1052, 602))
	_picture("sunflowers", _yard, Vector2(896, 606))
	_build_smoke()
	_house.position = Vector2(HOUSE, GROUND)
	_yard.add_child(_house)
	_yard.add_child(_back_dust)
	_build_hero()
	_purse.draw.connect(_draw_coins)
	_yard.add_child(_purse)
	_well.position = WELL
	_yard.add_child(_well)
	var front := _group()
	for i in 4:
		_picture("rooster_%d" % i, _rooster)
	_yard.add_child(_rooster)
	_yard.add_child(_hens)
	_yard.add_child(_front_dust)
	for thing in BRUSH_FRONT:
		_scatter(thing, Color(1.12, 1.15, 0.9))   # ближе к нам — темнее
	for i in NEAR.size():
		_picture("near_%d" % (i % 4), _trunks, Vector2(NEAR[i], 830.0))
	_world.add_child(_trunks)
	var parts: Array[Node2D] = [front, front, far, far, far]
	_fence_part = parts
	_set_home(_home)

func _group() -> Node2D:
	var node := Node2D.new()
	_yard.add_child(node)
	return node

func _picture(name: String, parent: Node, at := Vector2.ZERO) -> Sprite2D:
	var sprite := Sprite2D.new()
	var spot: Array = SPOTS[name]
	sprite.texture = load(ART % name)
	sprite.centered = false
	sprite.position = at + Vector2(spot[0], spot[1])
	sprite.scale = Vector2.ONE / spot[2]
	sprite.set_meta("home", sprite.position)
	parent.add_child(sprite)
	return sprite

func _put_house(level: int) -> void:
	_swap(_house, "house_%d" % level)
	_smoke.emission_points = PackedVector2Array([SMOKE[level]])   # прежние клубы при этом не прыгают
	_smoke.emitting = true

func _put_well(level: int) -> void:
	_swap(_well, "well_%d" % level)

func _swap(holder: Node2D, name: String) -> void:
	for old in holder.get_children():
		old.queue_free()
	_picture(name, holder)

# Дальние сосны темнее
func _plant(tree: Array) -> void:
	var pine := Sprite2D.new()
	pine.texture = load(PINE % tree[2])
	pine.centered = false
	var zoom: float = tree[3] / pine.texture.get_size().y
	pine.scale = Vector2.ONE * zoom
	pine.position = Vector2(tree[0] - pine.texture.get_size().x * zoom / 2.0, tree[1] - tree[3])
	var light: float = 1.0 - (130.0 - (tree[1] - 574.0) * 2.0) / 255.0 * 0.86
	pine.modulate = Color(light, light * 1.03, light * 1.02)
	_yard.add_child(pine)
	_grass(Vector2(tree[0], tree[1]), FOOT[tree[2] - 1] * zoom / 106.0)

# Трава закрывает ровный низ картинки. wide — во сколько раз шире нарисованной
func _grass(at: Vector2, wide: float) -> Sprite2D:
	var grass := Node2D.new()
	grass.position = at
	grass.scale = Vector2(wide, minf(wide, 0.9)) * Vector2(-1.0 if absi(int(at.x)) % 2 else 1.0, 1.0)
	_yard.add_child(grass)
	return _picture("tuft_%d" % (absi(int(at.x)) % 3), grass)

# Куст, валун или пень
func _scatter(thing: Array, light: Color) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(BRUSH % thing[0])
	sprite.scale = Vector2.ONE * thing[3]
	sprite.position = Vector2(thing[1], thing[2])
	sprite.offset.y = -sprite.texture.get_height() / 2.0
	sprite.modulate = light
	_yard.add_child(sprite)
	_grass(sprite.position, sprite.texture.get_width() * thing[3] / 130.0).modulate = light.lerp(Color(1, 1, 1), 0.7).clamp(Color.BLACK, Color.WHITE)

func _build_smoke() -> void:
	_smoke = CPUParticles2D.new()
	_smoke.texture = load(ART % "puff_soft")
	_smoke.local_coords = true   # едет вместе с двором
	_smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	_smoke.amount = 26
	_smoke.lifetime = 5.0
	_smoke.preprocess = 5.0
	_smoke.direction = Vector2(0.05, -1)
	_smoke.spread = 7.0
	_smoke.gravity = Vector2(-7, 0)
	_smoke.initial_velocity_min = 32.0
	_smoke.initial_velocity_max = 40.0
	_smoke.scale_amount_min = 0.9
	_smoke.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.2))
	grow.add_point(Vector2(1, 0.95))
	_smoke.scale_amount_curve = grow
	var fading := Gradient.new()
	fading.set_color(0, Color(0.957, 0.902, 0.831, 0.38))
	fading.set_color(1, Color(0.957, 0.902, 0.831, 0.0))
	_smoke.color_ramp = fading
	_yard.add_child(_smoke)

# Кукла героя та же, что в игре, только без управления, камеры и света
func _build_hero() -> void:
	_body = PLAYER.instantiate()
	_body.set_script(null)
	_body.remove_from_group("player")
	_body.process_mode = Node.PROCESS_MODE_INHERIT
	for extra in ["Camera2D", "Light"]:
		_body.get_node(extra).free()
	_body.collision_layer = 0
	_body.collision_mask = 0
	_body.position = Vector2(-1, -33)
	_rig = _body.get_node("AnimatedSprite2D/Rig")
	_face = _rig.face
	_rig.stroll = 0.0
	_hero.position = Vector2(FROM, WAY)
	_hero.draw.connect(_draw_shadow)
	_hero.add_child(_body)
	_yard.add_child(_hero)
	var steps := HomeSteps.new()
	steps.rig = _rig
	_hero.add_child(steps)

# Темнее к краям, как в лесу
func _shade() -> void:
	var edges := TextureRect.new()
	var spread := GradientTexture2D.new()
	spread.fill = GradientTexture2D.FILL_RADIAL
	spread.fill_from = Vector2(0.5, 0.5)
	spread.fill_to = Vector2(1.1, 0.5)
	spread.width = 512
	spread.height = 288
	spread.gradient = Gradient.new()
	spread.gradient.set_color(0, Color(0.04, 0.05, 0.08, 0.0))
	spread.gradient.set_color(1, Color(0.04, 0.05, 0.08, 0.65))
	spread.gradient.add_point(0.58, Color(0.04, 0.05, 0.08, 0.0))
	edges.texture = spread
	edges.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(edges)
	move_child(edges, 1)

func _leader() -> Vector2:
	return Vector2(-Global.extra_view().x / 2.0 - 30.0 + _flown * FLOCK.x, 272.0 + _flown * FLOCK.y)

# «Га-га-га»: издали тихо, над двором громче всего, улетели — стихли. С лесом затихают вместе
func _hear_geese() -> void:
	if _flown <= 0.0 or not Sounds.has("Гуси"):
		return
	var half := 640.0 + Global.extra_view().x / 2.0
	var away := absf(_leader().x - 90.0 - 640.0) / half   # середина стаи: 0 — посреди экрана, 1 — у края
	if away > 1.3 or not _world.visible:
		if _honk:
			_honk.stop()
		return
	if not _honk:
		_honk = AudioStreamPlayer.new()
		_honk.bus = "Окружение"
		_honk.stream = Sounds.stream("Гуси")
		add_child(_honk)
	_honk.volume_db = Sounds.db("Гуси") - 14.0 * away * away + linear_to_db(maxf(_forest.loudness(), 0.001))
	if not _honk.playing:
		_honk.play()

# Гуси клином: вожак впереди, машут не в лад. Летят сами по себе, от камеры не зависят
func _draw_birds() -> void:
	if _flown <= 0.0:
		return
	var lead := _leader()
	_birds.draw_set_transform(lead, 0.0, Vector2.ONE * 1.4)
	for i in 9:
		var row := ceilf(i / 2.0)
		var side := -1.0 if i % 2 else 1.0
		var at := Vector2(-i * 18.0 + sin(_time * 0.9 + i * 1.7) * 2.5, side * row * 6.0 + sin(_time * 1.3 + i * 2.1) * 1.5)   # узкий клин
		var beat: int = [0, 1, 2, 3, 3, 2, 1, 0][int(_time * 15.0 + i * 2.6) % 8]
		_birds.draw_texture_rect(_geese[beat], Rect2(at - Vector2(20, 20 + (beat - 1.5) * 0.8), Vector2(40, 40)), false, Color(1, 1, 1, 0.92))
	_birds.draw_set_transform(Vector2.ZERO)

func _draw_shadow() -> void:
	var high := (-33.0 - _body.position.y) / 34.0
	_hero.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.18))
	_hero.draw_circle(Vector2.ZERO, 34.0 - 14.0 * high, Color(0.086, 0.141, 0.059, 0.5), true, -1.0, true)
	_hero.draw_set_transform(Vector2.ZERO)
	if _fright > 0.0:
		for angle in [-2.62, -2.09, -1.57, -1.05]:
			var away := Vector2(cos(angle), sin(angle))
			var from := Vector2(-10.0, _body.position.y - 52.0) + away * 74.0
			_hero.draw_line(from, from + away * 18.0, Color(0.055, 0.031, 0.024, _fright), 6.0, true)
			_hero.draw_line(from, from + away * 18.0, Color(1.0, 0.94, 0.75, _fright), 3.0, true)

# Из корзины дугой в крышу
func _draw_coins() -> void:
	var side := float(COIN.get_height())
	var from := Vector2(_hero.position.x + 22.0, WAY - 52.0)
	for coin in _coins:
		if coin[0] < 0.0:
			continue
		var k: float = coin[0] / 0.75
		var at: Vector2 = from.lerp(ROOF + Vector2(coin[1], 0), k) - Vector2(0, 4.0 * 190.0 * k * (1.0 - k))
		var frame := int(coin[0] * 18.0 + absf(coin[1])) % int(COIN.get_width() / side)
		_purse.draw_circle(at, 15.0, Color(1.0, 0.82, 0.38, 0.18))
		_purse.draw_texture_rect_region(COIN, Rect2(at - Vector2(13, 13), Vector2(26, 26)), Rect2(frame * side, 0, side, side))

# Шаги по тропинке
class HomeSteps extends Node:
	var rig: HeroRig
	var _step: int = 0

	func _process(_delta: float) -> void:
		var step := floori(rig.phase / PI)
		if step != _step:
			_step = step
			if rig.stroll > 0.0:
				Sounds.ui("Шаг_земля")
