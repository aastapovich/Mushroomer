class_name Izba
extends Node2D
## Первая часть заставки: утро, Лукьян дома за столом. Думает облачком, воюет с мухой, вытирает нос рукавом
## и решается идти по грибы. Запускает её intro_scene.gd, тексты — Story.IZBA_SCENE.
## Комнату рисует tools/story/izba_generator.py, самого Лукьяна — izba_alive.py. Лицо — izba_face.gd, муха — izba_fly.gd.
## Координаты — точки кадра 1280×720.

const ART := "res://Assets/Story/Izba/"
# Левый верхний угол каждой части в кадре: печатает генератор
const SPOTS := {
	"flame_0": Vector2(165, 325), "flame_1": Vector2(173, 356), "flame_2": Vector2(182, 390), "body": Vector2(456, 376),
	"table": Vector2(186, 396), "mug": Vector2(624, 469), "arm_rest": Vector2(426, 408), "arm_mug": Vector2(714, 408),
	"hand_back": Vector2(538, 493), "hand_top": Vector2(542, 512), "hand_grip": Vector2(658, 480),
	"finger_0": Vector2(577, 501), "finger_1": Vector2(579, 513), "finger_2": Vector2(580, 525), "finger_3": Vector2(576, 536),
	"wipe_upper": Vector2(-36, -36), "wipe_elbow": Vector2(-31, -31), "wipe_joint": Vector2(-36, -36), "wipe_fore": Vector2(-33, -35), "wipe_hand": Vector2(-19, -36),
	"pendulum": Vector2(448, 293), "doors_open": Vector2(433, 141), "doors_shut": Vector2(446, 133), "cuckoo": Vector2(436, 137),
	"hand_minute": Vector2(463, 204), "hand_hour": Vector2(457, 206),
	"cloud": Vector2(703, 93), "bubble": Vector2(382, 284),
}
# Второй дом: своя комната. Обновки — после второго уровня (dressed): красная рубашка и вышитая скатерть (izba_alive.py и izba2_dress.py).
# Лежат в папке 2, остальные части общие
const NEW_SPOTS := {"body": Vector2(456, 376), "arm_rest": Vector2(426, 408), "arm_mug": Vector2(714, 408), "table": Vector2(186, 353), "wipe_upper": Vector2(-36, -36), "wipe_elbow": Vector2(-31, -31), "wipe_fore": Vector2(-33, -35)}
# В новой комнате мелочи отдельно, чтобы подпрыгивали от шагов лавки: [место, где стоит или за что висит]
const LOOSE := {"herb": [Vector2(974, 317), Vector2(1014, 434)], "basket": [Vector2(993, 405), Vector2(1068, 552)], "pot": [Vector2(290, 385), Vector2(329, 452)],
	"bagels": [Vector2(549, 82), Vector2(650, 88)], "onion": [Vector2(1170, 89), Vector2(1196, 92)], "table_bare": [Vector2(186, 511), Vector2.ZERO], "jug": [Vector2(828, 396), Vector2(884, 548)]}
# Кто как подпрыгивает: высота, наклон, опоздание. Кружка и рука на ней — одинаково, рука на столе — вместе с пальцами
const HOPS := {"basket": [6.0, -0.035, 0.0], "herb": [5.0, 0.05, 0.0], "jug": [6.0, 0.04, 0.03], "table": [2.0, 0.0, 0.02], "table_bare": [2.0, 0.0, 0.02],
	"mug": [7.0, 0.0, 0.03], "hand_grip": [7.0, 0.0, 0.03], "arm_mug": [6.0, 0.0, 0.03], "body": [4.0, 0.0, 0.05], "pot": [4.0, -0.04, 0.05],
	"arm_rest": [5.0, 0.0, 0.04], "hand_back": [5.0, 0.0, 0.04], "hand_top": [5.0, 0.0, 0.04], "finger_0": [5.0, 0.0, 0.04], "finger_1": [5.0, 0.0, 0.04], "finger_2": [5.0, 0.0, 0.04], "finger_3": [5.0, 0.0, 0.04]}
const FACE_HOP := [6.0, 0.0, 0.07]   # голова чуть позже плеч
const BEAM := 98.0                   # низ матицы: отсюда сыплется пыль
const PANE := Vector2(940, 200)      # стёкла окна без рам и занавесок: сквозь них видно, что на дворе
const PANE_FROM := 866.0             # лавка идёт мимо окна: откуда, где середина окна, как быстро
const PANE_MIDDLE := 1062.0
const PANE_PACE := 46.0
const PANE_GROUND := 424.0
const FAR := 0.36                    # она на дворе: во сколько раз мельче
const MUG_TOP := Vector2(684, 480)
const SPOUT := Vector2(322, 362)     # чайник на самоваре: над ним пар
const ROOM := Vector2(-660, -60)     # комната нарисована шире и выше кадра: для экранов от 4:3 до 32:9
const ROOM_ZOOM := 1.5               # и крупнее в полтора раза, остальное — вдвое

const HERO := Vector2(634, 292)      # переносица
const NECK := HERO + Vector2(4, 120)
const SEAT := HERO + Vector2(0, 262) # отсюда растёт при вдохе
const SHOULDER := HERO + Vector2(-116, 152)
const UPPER := 93.0                  # плечо и предплечье на рисунке
const FORE := 170.0
const ARM_TINT := Color(0.951, 0.948, 0.946)  # эта рука рисована без света комнаты
# Куда ставит локоть и запястье: на столе, рукав у носа и край, до которого ведёт
const ARM := ["joint", "upper", "hand", "fore", "elbow"]  # снизу вверх
const KNUCKLES := [Vector2(587.3, 516.9), Vector2(590.3, 526.7), Vector2(590.3, 536.9), Vector2(586.1, 546.2)]  # вокруг них пальцы и стучат
const DRUM := 2.3                    # перестуков в секунду
const REST_HAND := ["arm_rest", "hand_back", "hand_top", "finger_0", "finger_1", "finger_2", "finger_3"]
const ON_TABLE := [HERO + Vector2(-172, 226), HERO + Vector2(-88, 240)]
const AT_NOSE := [HERO + Vector2(-164, 88), HERO + Vector2(34, 44)]
const ACROSS := [HERO + Vector2(-140, 68), HERO + Vector2(80, 32)]

const TONGUES := [[-34.0, 0.66, 0.85], [0.0, 1.0, 1.0], [36.0, 0.82, 0.96], [62.0, 0.5, 0.7]]  # сдвиг, высота, ширина языков огня
const FIRE := Vector2(196, 440)
const MOTES := 42
const DIAL := Vector2(466, 230)      # середина часов с кукушкой
const HATCH := Vector2(466, 162)     # окошко кукушки
const SWING := 0.6                   # маятник: секунд от тика до тика
const CALL := 1.05                   # одно «ку-ку»
const ON_NOSE := Vector2(15, 3)      # сюда муха садится на лице: от переносицы
const GLANCE := 1.8                  # сколько смотрит в сторону, прежде чем снова глядеть прямо
const AHEAD := Vector2.ZERO          # куда глядят глаза: прямо на нас, на облачко, на часы, на палку в углу, в окно
const TO_CLOUD := Vector2(6.1, -2.5)
const TO_CLOCK := Vector2(-7.0, -2.0)
const TO_STICK := Vector2(8.0, 1.0)
const TO_WINDOW := Vector2(8.0, -0.5)
const INK := Color(0.055, 0.043, 0.039)

var house: int = 0                   # какой у него дом: от этого зависит обстановка (home.gd)
var dressed: bool = false            # красная рубашка, вышитая скатерть и самовар
var hour: int = 1                    # который час на ходиках: номер уровня

var _time: float = 0.0
var _face: IzbaFace
var _gaze := AHEAD                   # куда хочет глядеть
var _watching: bool = false          # следит за мухой, каждым глазом сам
var _sniff: float = 0.0              # 1 — нос сморщен, усы ходят ходуном
var _nod: float = 0.0                # наклон головы
var _turn: float = 0.0               # голова тянется за мухой
var _push: float = 0.0               # рукав сдвигает нос
var _shut: bool = false              # глаза зажмурены
var _blink_in: float = 1.2
var _drumming: bool = false          # барабанит пальцами по столу
var _beat: float = 0.0
var _puff: float = 1.0               # струя воздуха: 0 — только дунул, 1 — растаяла
var _elbow: Vector2 = ON_TABLE[0]
var _wrist: Vector2 = ON_TABLE[1]

var _parts := {}
var _flames: Array[Node2D] = []
var _dust: Array = []
var _bubbles: Array[Node2D] = []
var _cloud: Node2D
var _words: Label
var _glow: Sprite2D
var _air := Node2D.new()             # пылинки, капли, пар
var _fire_sound: AudioStreamPlayer
var _fly_sound: AudioStreamPlayer
var _fly: IzbaFly
var _fly_loud: float = 0.0           # громкость звука, когда муха в воздухе
var _buzz: float = 1.0               # 0 — сидит и молчит
var _hush: float = 1.0
var _hut: Node2D                     # лавка за окном
var _hut_legs: ChickenLegs
var _hut_at: float = 0.0
var _jolt: float = 0.0               # 1 — от её шага всё подпрыгнуло
var _force: float = 0.0              # сила последнего шага
var _since: float = 9.0              # и сколько после него прошло
var _swing := Vector2.ZERO           # лук и баранки качаются: отклонение и скорость
var _crumbs: Array = []              # пыль с потолка: [место, скорость, сколько летит]
var _drops: Array = []               # капли из кружки: [место, скорость]
var _act: Tween
var _thought: Tween
var _eyes: Tween

func _ready() -> void:
	var room := Sprite2D.new()
	room.texture = load(ART + ("2/" if house > 0 else "") + "room.png")
	room.centered = false
	room.position = ROOM
	room.scale = Vector2.ONE / ROOM_ZOOM
	add_child(room)
	if house > 0:
		_build_pane()
		for name in ["herb", "basket", "pot", "bagels", "onion"]:
			_part(name, self, LOOSE[name][1])
	_build_fire()
	_part("pendulum", self, DIAL + Vector2(0, 40))
	_part("doors_shut", self, HATCH)
	_part("doors_open", self, HATCH).hide()
	_part("cuckoo", self, HATCH).hide()
	_part("hand_minute", self, DIAL)
	_part("hand_hour", self, DIAL).rotation = TAU * hour / 12.0
	_part("body", self, SEAT)
	_face = IzbaFace.new()
	_face.position = NECK
	add_child(_face)
	if house > 0 and not dressed:
		_part("table_bare", self, Vector2.ZERO)
		_part("jug", self, LOOSE.jug[1])
	else:
		_part("table", self, Vector2.ZERO)
	_part("mug", self, Vector2.ZERO)
	_part("hand_grip", self, SEAT)
	_part("arm_mug", self, SEAT)
	_part("hand_back", self, SEAT)
	for i in 4:
		_part("finger_%d" % i, self, KNUCKLES[i])
	_part("hand_top", self, SEAT)
	_part("arm_rest", self, SEAT)    # манжета лежит поверх кисти
	for link in ARM:
		var part := _part("wipe_" + link, self, Vector2.ZERO)
		part.modulate = ARM_TINT
		part.hide()
	_build_air()
	_fly = IzbaFly.new()
	add_child(_fly)
	_build_cloud()
	_fire_sound = Sounds.loop("Печь_треск", self)
	_fly_sound = Sounds.loop("Муха", self)
	_fly_loud = _fly_sound.volume_db
	get_viewport().size_changed.connect(_fit)
	_fit()
	_process(0.0)

## Вся сценка. Кадр обрывает пробел, Esc — всё сразу
func play(scene: Cutscene) -> void:
	var closer := create_tween()     # медленный наезд, лицо остаётся на месте
	closer.tween_method(func(zoom: float): scale = Vector2.ONE * zoom; _fit(), 1.0, 1.05, 20.0)
	# 1. Кукушка отсчитала часы. Замечтался, постукивает пальцами
	_ring()
	if not await scene.hold(1.3 + hour * CALL):
		return
	_face.take("dreamy", 0.5)
	_drumming = true
	_think(Story.IZBA_SCENE[0], TO_CLOUD)
	if not await scene.hold(4.6):
		return
	# 2. Муха. Пробел пропускает её всю
	_forget()
	await _pester(scene)
	_fly.release()
	_watching = false
	_calm()
	_face.take("calm", 0.3)
	if not await scene.hold(0.8):
		return
	# 3. Решился
	_decide()
	if not await scene.hold(3.4):
		return
	# 4. Косится на палку в углу
	_forget()
	_glance(TO_STICK, 1.1)
	_nod_to(0.045, 0.35)
	await scene.hold(1.7)

# Муха садится на нос. Гонял усами, надулся, сдул — а она вернулась. Шмыгнул и вытер нос рукавом
func _pester(scene: Cutscene) -> void:
	_drumming = false
	_watching = true
	_face.take("curious", 0.4)
	_fly.go(_face, IzbaFace.spot(ON_NOSE), 1.9, [Vector2(770, 380), Vector2(800, 200), Vector2(660, 118), Vector2(500, 190), Vector2(560, 330)])
	if not await _wait(scene, 1.95):
		return
	_face.take("amazed", 0.14)       # глаза сошлись на носу
	if not await _wait(scene, 0.85):
		return
	_face.take("angry", 0.25)
	_act = create_tween()
	_act.tween_method(func(k: float): _face.whisk = Vector2(sin(k * 20.0), -sin(k * 20.0)) * 3.6 * sin(k * PI), 0.0, 1.0, 0.8)
	if not await _wait(scene, 0.85):
		return
	_face.take("puffed", 0.4)
	if not await _wait(scene, 0.65):
		return
	_face.take("blowing", 0.1)
	Sounds.ui("Дунул")
	create_tween().tween_property(self, "_puff", 1.0, 0.34).from(0.0)
	_fly.go(null, Vector2(1010, 190), 0.8, [Vector2(690, 230), Vector2(800, 120)])
	if not await _wait(scene, 0.45):
		return
	_watching = false
	_face.take("smug", 0.35)         # доволен: сдул
	_act = create_tween()
	_act.tween_interval(0.4)
	_act.tween_method(func(k: float): _face.lift = 3.0 * sin(k * TAU * 2.0), 0.0, 1.0, 0.6)
	if not await _wait(scene, 0.75):
		return
	_fly.go(_face, IzbaFace.spot(ON_NOSE), 0.85, [Vector2(960, 300), Vector2(780, 230)])
	if not await _wait(scene, 0.85):
		return
	_watching = true
	_face.take("oops", 0.15)
	if not await _wait(scene, 0.65):
		return
	_watching = false
	_face.take("tired", 0.4)         # смирился
	if not await _wait(scene, 0.8):
		return
	_do_sniff()
	if not await _wait(scene, 1.4):
		return
	_fly.release()
	_do_wipe()
	await _wait(scene, 2.9)

# false — нажали пробел или Esc
func _wait(scene: Cutscene, time: float) -> bool:
	return await scene.hold(time) and not scene._next

## Вернулся домой: сидит, слушает часы, думает о своём. Облачко остаётся, пока игрок выбирает (home_scene.gd)
func rest(scene: Cutscene, thought: String) -> void:
	_ring()
	if not await scene.hold(1.3 + hour * CALL):
		_gaze = AHEAD
		return
	_face.take("dreamy", 0.5)
	_drumming = true
	_think(thought, TO_CLOUD)
	await scene.hold(1.6)

## Отдых кончился: на дворе тяжёлые шаги, кружка подпрыгивает, мимо окна на курьих ножках идёт лавка
func startle(scene: Cutscene) -> void:
	if not await scene.hold(1.6):
		return
	_hut.show()
	_hut_legs.plant()
	_hut_legs.walking = true
	if not await scene.hold(1.0):    # первые шаги: ещё не понял
		return
	_forget()
	_drumming = false
	_face.take("oops", 0.2)
	if not await scene.hold(1.3):
		return
	_glance(TO_WINDOW, 60.0)
	_face.take("wary", 0.35)
	_nod_to(0.045, 0.3)
	if not await scene.hold(1.9):
		return
	_face.take("amazed", 0.15)
	_nod_to(-0.03, 0.15)
	scene.say(Story.WOW)
	Sounds.ui("Герой_ого")
	if not await scene.hold(0.9):
		return
	_face.take("happy", 0.3)
	await scene.hold(1.0)

## Печь и муха стихают
func hush(time: float) -> void:
	create_tween().tween_property(_fire_sound, "volume_db", -50.0, time)
	create_tween().tween_property(self, "_hush", 0.0, time)

# ─── Что делает Лукьян ───────────────────────────────────────────────────────

func _do_sniff() -> void:
	_act = create_tween()
	Sounds.ui("Шмыг_носом")
	for pull in [[0.0, 0.22, 0.7], [0.2, 0.34, 1.0]]:  # два вдоха, как в звуке
		_act.tween_interval(pull[0])
		_act.tween_property(self, "_sniff", pull[2], pull[1] * 0.4)
		_act.parallel().tween_property(self, "_nod", -0.035 * pull[2], pull[1])
		_act.tween_interval(pull[1] * 0.6)
		_act.tween_property(self, "_sniff", 0.0, 0.1)
	_act.tween_property(self, "_nod", 0.0, 0.3)

func _do_wipe() -> void:
	_calm()
	_show_arm(true)
	_act = create_tween()
	_move_arm(AT_NOSE, 0.42)
	_act.parallel().tween_property(self, "_nod", 0.05, 0.42)
	_act.parallel().tween_callback(func(): _shut = true).set_delay(0.25)
	_act.tween_callback(Sounds.ui.bind("Рукав"))
	for side in [[ACROSS, 7.0, -0.03], [AT_NOSE, -5.0, 0.04], [ACROSS, 7.0, -0.03]]:
		_move_arm(side[0], 0.28)
		_act.parallel().tween_property(self, "_push", side[1], 0.28)
		_act.parallel().tween_property(self, "_nod", side[2], 0.28)
	_act.tween_interval(0.12)
	_move_arm(ON_TABLE, 0.5)
	_act.parallel().tween_property(self, "_push", 0.0, 0.2)
	_act.parallel().tween_property(self, "_nod", 0.0, 0.5)
	_act.parallel().tween_callback(func(): _shut = false).set_delay(0.3)
	_act.tween_callback(_show_arm.bind(false))

func _move_arm(to: Array, time: float) -> void:
	_act.tween_property(self, "_elbow", to[0], time).set_trans(Tween.TRANS_SINE)
	_act.parallel().tween_property(self, "_wrist", to[1], time).set_trans(Tween.TRANS_SINE)

func _decide() -> void:
	_calm()
	_face.take("happy", 0.25)
	_act = create_tween()
	_act.tween_property(self, "_nod", -0.03, 0.25)
	_act.tween_property(self, "_nod", 0.03, 0.2)  # кивнул сам себе
	_act.tween_property(self, "_nod", 0.0, 0.3)
	_think(Story.IZBA_SCENE[1], TO_CLOUD)

# Бросает всё, что делал: нажали пробел посреди движения
func _calm() -> void:
	if _act:
		_act.kill()
	_shut = false
	_drumming = false
	_face.whisk = Vector2.ZERO
	_face.lift = 0.0
	_sniff = 0.0
	_push = 0.0
	_nod = 0.0
	_elbow = ON_TABLE[0]
	_wrist = ON_TABLE[1]
	_show_arm(false)

func _nod_to(angle: float, time: float) -> void:
	_act = create_tween()
	_act.tween_property(self, "_nod", angle, time).set_trans(Tween.TRANS_SINE)

# На столе лежит одна картинка руки, в движении — другая, из звеньев
func _show_arm(moving: bool) -> void:
	for name in REST_HAND:
		_parts[name].visible = not moving
	for link in ARM:
		_parts["wipe_" + link].visible = moving

# ─── Мысли ───────────────────────────────────────────────────────────────────

# Отвёл глаза — и через столько секунд снова смотрит прямо
func _glance(where: Vector2, time: float = GLANCE) -> void:
	if _eyes:
		_eyes.kill()
	_gaze = where
	_eyes = create_tween()
	_eyes.tween_interval(time)
	_eyes.tween_callback(func(): _gaze = AHEAD; _blink_in = 0.0)  # моргнул и вернулся

func _think(text: String, look: Vector2) -> void:
	_glance(look)
	_words.text = text
	_words.add_theme_font_size_override("font_size", 22 if Lang.t(text).count("\n") > 1 else 27)
	_new_thought()
	for bubble in _bubbles:
		_thought.tween_property(bubble, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_thought.tween_property(_cloud, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_thought.parallel().tween_property(_cloud, "modulate:a", 1.0, 0.15)

func _forget() -> void:
	_gaze = AHEAD
	_new_thought()
	_thought.set_parallel(true)
	_thought.tween_property(_cloud, "modulate:a", 0.0, 0.45)
	_thought.tween_property(_cloud, "scale", Vector2(1.12, 1.12), 0.45)
	for bubble in _bubbles:
		_thought.tween_property(bubble, "scale", Vector2.ZERO, 0.3)
	_thought.chain().tween_property(_cloud, "scale", Vector2.ZERO, 0.0)

func _new_thought() -> void:
	if _thought:
		_thought.kill()
	_thought = create_tween()

func _build_cloud() -> void:
	for spot in [[731.0, 243.0, 0.6], [748.0, 224.0, 1.0]]:
		var bubble := Node2D.new()
		var picture := _picture("bubble")
		picture.centered = true
		picture.scale *= spot[2]
		bubble.position = Vector2(spot[0], spot[1])
		bubble.scale = Vector2.ZERO
		bubble.add_child(picture)
		add_child(bubble)
		_bubbles.append(bubble)
	_cloud = _part("cloud", self, Vector2(890, 172))
	_cloud.scale = Vector2.ZERO
	_cloud.modulate.a = 0.0
	_words = Label.new()
	_words.add_theme_font_override("font", Wood.TEXT_FONT)
	_words.add_theme_font_size_override("font_size", 27)
	_words.add_theme_constant_override("line_spacing", -3)
	_words.add_theme_color_override("font_color", Color(0.227, 0.141, 0.075))
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.size = Vector2(300, 120)
	_words.position = Vector2(-150, -60)
	_cloud.add_child(_words)

# Кукушка выскакивает и кукует столько раз, который час
func _ring() -> void:
	var bird: Node2D = _parts["cuckoo"]
	bird.scale = Vector2.ONE * 0.5
	_glance(TO_CLOCK, 0.6 + hour * CALL)
	var tween := create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(_open_hatch.bind(true))
	for i in hour:
		tween.tween_callback(Sounds.ui.bind("Кукушка"))
		tween.tween_property(bird, "scale", Vector2.ONE * 1.12, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for bow in [-0.16, 0.0, -0.16, 0.0]:  # кланяется на каждый слог
			tween.tween_property(bird, "rotation", bow, 0.17).set_trans(Tween.TRANS_SINE)
		tween.tween_property(bird, "scale", Vector2.ONE * 0.5, 0.15)
		tween.tween_interval(CALL - 0.95)
	tween.tween_callback(_open_hatch.bind(false))

func _open_hatch(open: bool) -> void:
	_parts["doors_shut"].visible = not open
	_parts["doors_open"].visible = open
	_parts["cuckoo"].visible = open

# ─── За окном ────────────────────────────────────────────────────────────────

# Лавка та же, что на болоте, только маленькая. Видно её лишь там, где стекло
func _build_pane() -> void:
	var glass := Sprite2D.new()
	glass.texture = load(ART + "2/pane.png")
	glass.centered = false
	glass.position = PANE
	glass.scale = Vector2(0.5, 0.5)
	glass.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(glass)
	_hut = Node2D.new()
	_hut.scale = Vector2(2.0, 2.0)   # внутри стекла точки кадра вдвое мельче
	_hut.hide()
	glass.add_child(_hut)
	_hut_at = PANE_FROM
	var look := Node2D.new()
	look.scale = Vector2.ONE * FAR
	look.modulate = Color(1.0, 0.94, 0.84)   # утренний воздух
	_hut.add_child(look)
	_hut_legs = ChickenLegs.new()
	look.add_child(_hut_legs)
	for layer in ["back", "inside", "front", "light"]:
		var part := Sprite2D.new()
		var path := "res://Assets/World/Shop/shop1_%s.png" % layer
		var translated := path.replace(".png", "_%s.png" % Lang.now)   # вывеска на другом языке
		part.texture = load(translated if ResourceLoader.exists(translated) else path)
		part.centered = false
		part.scale = Vector2(0.5, 0.5)
		part.offset = -Vector2(300, 530) * 2.0   # shop_visual.gd, ORIGIN
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		look.add_child(part)
	_hut_legs.stomped.connect(func(_at): _on_stomp())

func _walk_hut(delta: float) -> void:
	_hut_at += PANE_PACE * delta
	_hut.position = (Vector2(_hut_at, PANE_GROUND) - PANE) * 2.0
	_hut_legs.lift = ChickenLegs.STAND + sin(_time * TAU / (ChickenLegs.STEP_TIME * 2.0)) * 10.0
	var close := 1.0 - clampf(absf(_hut_at - PANE_MIDDLE) / 150.0, 0.0, 1.0)
	modulate = Color.WHITE.lerp(Color(0.8, 0.79, 0.84), close)   # заслонила свет

func _on_stomp() -> void:
	Sounds.ui("Лавка_шаг")
	_jolt = clampf(1.15 - absf(_hut_at - PANE_MIDDLE) / 260.0, 0.3, 1.0)
	_force = _jolt
	_since = 0.0
	_swing.y += 0.55 * _force * (1.0 if _swing.y >= 0.0 else -1.0)   # подталкивает в такт
	for i in int(3.0 * _jolt) + 1:
		_crumbs.append([Vector2(randf_range(400, 1180), BEAM), Vector2(randf_range(-6, 6), randf_range(20, 70)), 0.0])
	for i in int(4.0 * _jolt):
		_drops.append([MUG_TOP + Vector2(randf_range(-22, 22), 0), Vector2(randf_range(-60, 60), randf_range(-230, -120) * _jolt)])

# На сколько вещь сейчас над своим местом: подскочила и ещё раз чуть-чуть
func _hop(what: Array) -> float:
	var t: float = _since - what[2]
	if t <= 0.0 or t >= 0.32:
		return 0.0
	return what[0] * _force * (sin(t / 0.2 * PI) if t < 0.2 else 0.3 * sin((t - 0.2) / 0.12 * PI))

func _bounce_all(delta: float) -> void:
	_since += delta
	for name in HOPS:
		if _parts.has(name):
			var high := _hop(HOPS[name])
			_parts[name].position = _parts[name].get_meta("home") - Vector2(0, high)
			if HOPS[name][1] != 0.0:
				_parts[name].rotation = HOPS[name][1] * high / HOPS[name][0]
	_swing.y -= (_swing.x * 40.0 + _swing.y * 1.8) * delta
	_swing.x += _swing.y * delta
	_parts.onion.rotation = _swing.x
	_parts.bagels.rotation = _swing.x * 0.12
	_parts.bagels.scale.y = 1.0 + _swing.x * 0.8
	for crumb in _crumbs:
		crumb[2] += delta
		crumb[1].y += 90.0 * delta
		crumb[0] += crumb[1] * delta
	_crumbs = _crumbs.filter(func(crumb): return crumb[2] < 1.8)

# ─── Комната ─────────────────────────────────────────────────────────────────

func _build_fire() -> void:
	_glow = Sprite2D.new()
	var spread := GradientTexture2D.new()
	spread.fill = GradientTexture2D.FILL_RADIAL
	spread.fill_from = Vector2(0.5, 0.5)
	spread.fill_to = Vector2(1.0, 0.5)
	spread.width = 256
	spread.height = 256
	spread.gradient = Gradient.new()
	spread.gradient.set_color(0, Color(1.0, 0.5, 0.16))
	spread.gradient.set_color(1, Color(0, 0, 0))
	_glow.texture = spread
	_glow.material = CanvasItemMaterial.new()
	_glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.position = FIRE + Vector2(12, -20)
	for layer in 3:  # сначала все рыжие языки, поверх жёлтые
		for tongue in TONGUES:
			var flame := _part("flame_%d" % layer, self, FIRE)
			flame.position.x += tongue[0]
			_flames.append(flame)
	add_child(_glow)

func _build_air() -> void:
	for i in MOTES:
		_dust.append([randf(), randf_range(-1, 1), randf_range(0.6, 1.5), randf() * TAU, randf_range(0.012, 0.03)])
	_air.draw.connect(_draw_air)
	add_child(_air)

# Пылинки плывут в луче от окна к столу
func _draw_air() -> void:
	for mote in _dust:
		var along: float = fposmod(mote[0] + _time * mote[4], 1.0)
		var at := Vector2(1050.0 - along * 420.0 + mote[1] * 90.0 * (1.0 + along * 0.6), 280.0 + along * 270.0 + sin(_time * 0.6 + mote[3]) * 14.0)
		var shine := sin(along * PI) * (0.45 + 0.3 * sin(_time * 1.7 + mote[3]))
		_air.draw_circle(at, mote[2], Color(1.0, 0.93, 0.74, shine))
	for crumb in _crumbs:
		_air.draw_circle(crumb[0], 1.8, Color(0.86, 0.76, 0.58, 0.75 * minf(1.0, (1.8 - crumb[2]) * 2.0)))
	for drop in _drops:
		_air.draw_circle(drop[0], 3.6, INK)
		_air.draw_circle(drop[0], 2.4, Color(1.0, 0.97, 0.9))
	if dressed:   # пар над самоваром
		for i in 9:
			var rise := fposmod(_time * 0.22 + i / 9.0, 1.0)
			_air.draw_circle(SPOUT + Vector2(sin(_time * 1.1 + rise * 6.0) * 9.0 * rise, -78.0 * rise), 4.0 + 13.0 * rise, Color(1.0, 0.96, 0.9, 0.11 * (1.0 - rise)))
	if _puff < 1.0:   # дунул вверх, на нос
		for side in [-1.6, -0.5, 0.6, 1.7]:
			_air.draw_polyline(IzbaFace.curve([HERO + Vector2(12 + side * 6, 68 - _puff * 30), HERO + Vector2(16 + side * (16 + _puff * 26), 38 - _puff * 60), HERO + Vector2(18 + side * (22 + _puff * 40), 4 - _puff * 84)], false), Color(1, 1, 1, 0.78 * (1.0 - _puff)), 3.0, true)

# На широком экране кадр посередине, а по сторонам видно больше избы
func _fit() -> void:
	position = Global.extra_view() / 2.0 + HERO * (1.0 - scale.x) + Vector2(0, 3.0 * _jolt * sin(_time * 55.0))

func _process(delta: float) -> void:
	_time += delta
	# шаги лавки: всё вздрагивает и подскакивает, каждая вещь по-своему
	if _hut and _hut.visible:
		_walk_hut(delta)
		_jolt = move_toward(_jolt, 0.0, delta * 3.6)
		_bounce_all(delta)
		for drop in _drops:
			drop[1].y += 900.0 * delta
			drop[0] += drop[1] * delta
		_drops = _drops.filter(func(drop): return drop[0].y < 545.0)
		_fit()
	# огонь: каждый язык дышит по-своему
	for i in _flames.size():
		var tongue: Array = TONGUES[i % TONGUES.size()]
		var beat := i % TONGUES.size() * 1.9 + floorf(float(i) / TONGUES.size()) * 0.5
		_flames[i].scale = Vector2(tongue[2], tongue[1] * (1.0 + 0.13 * sin(_time * 7.3 + beat) + 0.08 * sin(_time * 12.1 + beat * 2.3)))
		_flames[i].skew = 0.10 * sin(_time * 4.7 + beat) + 0.05 * sin(_time * 9.4 + beat)
	var flicker := 0.5 + 0.22 * sin(_time * 6.1) + 0.16 * sin(_time * 10.7 + 1.0) + 0.12 * sin(_time * 17.3)
	_glow.modulate.a = 0.16 + 0.16 * flicker
	_glow.scale = Vector2(2.7, 2.2) * (1.0 + 0.05 * flicker)
	# маятник
	_parts["pendulum"].rotation = sin(_time * PI / SWING) * 0.2
	if floorf(_time / SWING) != floorf((_time - delta) / SWING):
		Sounds.ui("Часы_тик")
	# дыхание
	var breath := 0.5 + 0.5 * sin(_time * 1.9)
	for name in ["body", "arm_mug", "arm_rest"]:
		_parts[name].scale.y = 1.0 + (0.014 if name == "body" else 0.006) * breath
	_follow(delta)
	_face.position = NECK + Vector2(0, _face.now.dy - 2.4 * breath - _hop(FACE_HOP))
	_face.rotation = _nod + _turn + deg_to_rad(_face.now.tilt) + 0.012 * sin(_time * 0.8)
	_face.sniff = _sniff
	_face.push = _push
	_blink_in -= delta
	if _blink_in < -0.13:
		_blink_in = randf_range(1.8, 4.2)
	_face.blink = move_toward(_face.blink, 1.0 if _shut or _sniff > 0.6 or _blink_in < 0.0 else 0.0, delta * 14.0)
	_drum(delta)
	# муха села — замолчала
	var buzz := _buzz
	_buzz = move_toward(_buzz, 0.0 if _fly.sits else 1.0, delta * 8.0)
	if buzz == 0.0 and _buzz > 0.0:
		_fly_sound.seek(randf_range(0.0, 7.0))   # дальше в записи есть тишина
	_fly_sound.volume_db = _fly_loud + linear_to_db(maxf(_buzz * _hush, 0.001))
	# облачко покачивается
	_cloud.position = Vector2(890, 172 + 2.5 * sin(_time * 1.6))
	if _parts["wipe_fore"].visible:
		_pose_arm()
	_air.queue_redraw()

# Глаза: вслед за мухой, каждый сам — на носу они сойдутся. Или оба туда, куда задумал
func _follow(delta: float) -> void:
	var soft := 1.0 - exp(-delta * 12.0)
	var fly := _face.to_local(_fly.global_position) + IzbaFace.NECK
	for i in 2:
		var to := _gaze
		if _watching:
			var away: Vector2 = fly - Vector2(IzbaFace.EYES[i][0], -10)
			to = away.normalized() * Vector2(8.4, 4.6) * minf(1.0, away.length() / 26.0)
		_face.look[i] = _face.look[i].lerp(to, soft)
	var turn := clampf(fly.x / 260.0, -1.0, 1.0) * 0.06 if _watching and not _fly.sits else 0.0
	_turn = lerpf(_turn, turn, soft * 0.5)

# Пальцы стучат по столу один за другим, от мизинца к указательному
func _drum(delta: float) -> void:
	var before := _beat
	_beat += delta * DRUM
	for i in 4:
		var late := (3 - i) * 0.13
		var up := maxf(0.0, sin((_beat - late) * TAU)) if _drumming else 0.0
		var finger: Node2D = _parts["finger_%d" % i]
		finger.rotation = lerpf(finger.rotation, -0.2 * up, 1.0 - exp(-delta * 40.0))
		if _drumming and floorf(_beat - late - 0.5) != floorf(before - late - 0.5):
			Sounds.ui("Палец_стук")

# Плечо и предплечье тянутся между суставами: рука то ложится к зрителю, то вытягивается поперёк лица
func _pose_arm() -> void:
	var fore := _wrist - _elbow
	_link("wipe_upper", SHOULDER, _elbow - SHOULDER, UPPER)
	_link("wipe_fore", _elbow, fore, FORE)
	_parts["wipe_elbow"].position = _elbow
	_parts["wipe_joint"].position = _elbow
	_parts["wipe_hand"].position = _wrist
	_parts["wipe_hand"].rotation = fore.angle() + 0.18

func _link(name: String, from: Vector2, span: Vector2, length: float) -> void:
	var part: Node2D = _parts[name]
	part.position = from
	part.rotation = span.angle()
	part.scale.x = span.length() / length

# ─── Сборка ──────────────────────────────────────────────────────────────────

func _is_new(name: String) -> bool:
	return dressed and NEW_SPOTS.has(name)

func _picture(name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + ("2/" if LOOSE.has(name) or _is_new(name) else "") + name + ".png")
	sprite.centered = false
	sprite.scale = Vector2(0.5, 0.5)
	return sprite

# Часть вращается и тянется вокруг pivot. На экране встаёт туда, где нарисована
func _part(name: String, parent: Node2D, pivot: Vector2) -> Node2D:
	var node := Node2D.new()
	var picture := _picture(name)
	picture.position = (LOOSE[name][0] if LOOSE.has(name) else (NEW_SPOTS if _is_new(name) else SPOTS)[name]) - pivot
	node.position = pivot - parent.get_meta("pivot", Vector2.ZERO)
	node.set_meta("pivot", pivot)
	node.set_meta("home", node.position)
	node.add_child(picture)
	parent.add_child(node)
	_parts[name] = node
	return node
