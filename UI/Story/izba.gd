class_name Izba
extends Node2D
## Первая часть заставки: утро, Лукьян дома за столом. Думает облачком, шмыгает носом, вытирает его рукавом
## и решается идти по грибы. Запускает её intro_scene.gd, тексты — Story.IZBA_SCENE.
## Картинки рисует tools/story/izba_generator.py. Координаты — точки кадра 1280×720.

const ART := "res://Assets/Story/Izba/"
# Левый верхний угол каждой части в кадре: печатает генератор
const SPOTS := {
	"flame_0": Vector2(165, 325), "flame_1": Vector2(173, 356), "flame_2": Vector2(182, 390), "body": Vector2(456, 376),
	"head": Vector2(534, 149), "whites": Vector2(583, 271), "rims": Vector2(580, 262), "blink": Vector2(580, 265),
	"smile": Vector2(599, 338), "grin": Vector2(595, 334), "moustache": Vector2(570, 317), "nose": Vector2(606, 262),
	"pupil_0": Vector2(597, 269), "brow_0": Vector2(572, 240), "pupil_1": Vector2(668, 269), "brow_1": Vector2(650, 239),
	"table": Vector2(186, 396), "mug": Vector2(624, 469), "arm_rest": Vector2(426, 408), "arm_mug": Vector2(678, 408),
	"wipe_upper": Vector2(-36, -36), "wipe_elbow": Vector2(-31, -31), "wipe_joint": Vector2(-36, -36), "wipe_fore": Vector2(-33, -42), "wipe_hand": Vector2(-16, -27),
	"cloud": Vector2(703, 93), "bubble": Vector2(382, 284),
}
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
const ON_TABLE := [HERO + Vector2(-172, 226), HERO + Vector2(-88, 240)]
const AT_NOSE := [HERO + Vector2(-164, 88), HERO + Vector2(34, 44)]
const ACROSS := [HERO + Vector2(-140, 68), HERO + Vector2(80, 32)]

const TONGUES := [[-34.0, 0.66, 0.85], [0.0, 1.0, 1.0], [36.0, 0.82, 0.96], [62.0, 0.5, 0.7]]  # сдвиг, высота, ширина языков огня
const FIRE := Vector2(196, 440)
const MOTES := 42
const JUG := Vector2(884, 392)       # горлышко: здесь вьётся муха
const RIM := Vector2(907, 399)       # а сюда садится
const FLY_SITS := [[11.25, 14.29], [17.15, 18.54], [25.15, 26.3]]  # секунды звука, где её не слышно: печатает tools/sound/izba_sounds.py
const TO_CLOUD := Vector2(1.5, -1.5) # куда глядят глаза: на облачко и на палку в углу
const TO_STICK := Vector2(4.5, 2.0)
const INK := Color(0.055, 0.043, 0.039)

var _time: float = 0.0
var _look := Vector2.ZERO            # куда глядит сейчас и куда хочет
var _gaze := Vector2.ZERO
var _brows: float = 0.0              # 1 — подняты
var _sniff: float = 0.0              # 1 — нос сморщен, усы ходят ходуном
var _nod: float = 0.0                # наклон головы
var _push: float = 0.0               # рукав сдвигает нос
var _shut: bool = false              # глаза зажмурены
var _blink_in: float = 1.2
var _elbow: Vector2 = ON_TABLE[0]
var _wrist: Vector2 = ON_TABLE[1]

var _parts := {}
var _flames: Array[Node2D] = []
var _dust: Array = []
var _bubbles: Array[Node2D] = []
var _cloud: Node2D
var _words: Label
var _glow: Sprite2D
var _air := Node2D.new()             # пылинки и муха
var _fire_sound: AudioStreamPlayer
var _fly_sound: AudioStreamPlayer
var _landed: float = 0.0             # 1 — муха сидит
var _act: Tween
var _thought: Tween

func _ready() -> void:
	var room := Sprite2D.new()
	room.texture = load(ART + "room.png")
	room.centered = false
	room.position = ROOM
	room.scale = Vector2.ONE / ROOM_ZOOM
	add_child(room)
	_build_fire()
	_part("body", self, SEAT)
	var head := _part("head", self, NECK)
	var eyes := _part("whites", head, HERO)
	var white: Sprite2D = eyes.get_child(0)
	white.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW  # зрачок не выходит за глаз
	for i in 2:
		var pupil := _picture("pupil_%d" % i)
		pupil.position = (SPOTS["pupil_%d" % i] - SPOTS["whites"]) * 2.0
		pupil.scale = Vector2.ONE
		white.add_child(pupil)
		_parts["pupil_%d" % i] = pupil
		pupil.set_meta("home", pupil.position)
	_part("rims", head, HERO)
	_part("blink", head, HERO).hide()
	_part("brow_0", head, HERO + Vector2(-34, -38))
	_part("brow_1", head, HERO + Vector2(42, -40))
	_part("smile", head, HERO + Vector2(9, 60))
	_part("grin", head, HERO + Vector2(9, 60)).hide()
	_part("moustache", head, HERO + Vector2(8, 42))
	_part("nose", head, HERO + Vector2(8, 0))
	_part("table", self, Vector2.ZERO)
	_part("mug", self, Vector2.ZERO)
	_part("arm_mug", self, SEAT)
	_part("arm_rest", self, SEAT)
	for link in ARM:
		var part := _part("wipe_" + link, self, Vector2.ZERO)
		part.modulate = ARM_TINT
		part.hide()
	_build_air()
	_build_cloud()
	_fire_sound = Sounds.loop("Печь_треск", self)
	_fly_sound = Sounds.loop("Муха", self)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_process(0.0)

## Вся сценка. Кадр обрывает пробел, Esc — всё сразу
func play(scene: Cutscene) -> void:
	var closer := create_tween()     # медленный наезд, лицо остаётся на месте
	closer.tween_method(func(zoom: float): scale = Vector2.ONE * zoom; _fit(), 1.0, 1.05, 20.0)
	# 1. Сидит, улыбается своим мыслям
	if not await scene.hold(1.6):
		return
	_think(Story.IZBA_SCENE[0], TO_CLOUD)
	if not await scene.hold(4.6):
		return
	# 2. Пауза. Шмыгнул, вытер нос рукавом
	_forget()
	if not await scene.hold(1.5):
		return
	_do_sniff()
	if not await scene.hold(1.5):
		return
	_do_wipe()
	if not await scene.hold(2.9):
		return
	_calm()
	if not await scene.hold(1.0):
		return
	# 3. Решился
	_decide()
	if not await scene.hold(3.4):
		return
	# 4. Косится на палку в углу
	_forget()
	_gaze = TO_STICK
	_nod_to(0.045, 0.35)
	await scene.hold(1.7)

## Печь и муха стихают
func hush(time: float) -> void:
	for sound in [_fire_sound, _fly_sound]:
		create_tween().tween_property(sound, "volume_db", -50.0, time)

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
	_parts["smile"].hide()
	_parts["grin"].show()
	_act = create_tween().set_parallel(true)
	_act.tween_property(self, "_brows", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_act.tween_property(self, "_nod", -0.03, 0.25)
	_act.chain().tween_property(self, "_nod", 0.03, 0.2)  # кивнул сам себе
	_act.chain().tween_property(self, "_nod", 0.0, 0.3)
	_think(Story.IZBA_SCENE[1], TO_CLOUD)

# Бросает всё, что делал: нажали пробел посреди движения
func _calm() -> void:
	if _act:
		_act.kill()
	_shut = false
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
	_parts["arm_rest"].visible = not moving
	for link in ARM:
		_parts["wipe_" + link].visible = moving

# ─── Мысли ───────────────────────────────────────────────────────────────────

func _think(text: String, look: Vector2) -> void:
	_gaze = look
	_words.text = text
	_words.add_theme_font_size_override("font_size", 22 if Lang.t(text).count("\n") > 1 else 27)
	_new_thought()
	for bubble in _bubbles:
		_thought.tween_property(bubble, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_thought.tween_property(_cloud, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_thought.parallel().tween_property(_cloud, "modulate:a", 1.0, 0.15)

func _forget() -> void:
	_gaze = Vector2.ZERO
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

# Пылинки плывут в луче от окна к столу, муха вьётся над квасом
func _draw_air() -> void:
	for mote in _dust:
		var along: float = fposmod(mote[0] + _time * mote[4], 1.0)
		var at := Vector2(1050.0 - along * 420.0 + mote[1] * 90.0 * (1.0 + along * 0.6), 280.0 + along * 270.0 + sin(_time * 0.6 + mote[3]) * 14.0)
		var shine := sin(along * PI) * (0.45 + 0.3 * sin(_time * 1.7 + mote[3]))
		_air.draw_circle(at, mote[2], Color(1.0, 0.93, 0.74, shine))
	var t := _time * 1.5
	var fly := JUG + Vector2(sin(t * 1.3) * 46.0 + sin(t * 3.7) * 12.0, -22.0 + sin(t * 2.1) * 15.0 + cos(t * 4.9) * 6.0)
	fly = fly.lerp(RIM, smoothstep(0.0, 1.0, _landed))
	var flap := absf(sin(_time * 60.0)) if _landed < 0.95 else 0.0
	for side in [-1.0, 1.0]:
		_air.draw_line(fly, fly + Vector2(side * 4.5, -2.0 - 3.0 * flap), Color(0.9, 0.93, 1.0, 0.55), 2.4, true)
	_air.draw_circle(fly, 2.7, INK)

# На широком экране кадр посередине, а по сторонам видно больше избы
func _fit() -> void:
	position = Global.extra_view() / 2.0 + HERO * (1.0 - scale.x)

func _process(delta: float) -> void:
	_time += delta
	# огонь: каждый язык дышит по-своему
	for i in _flames.size():
		var tongue: Array = TONGUES[i % TONGUES.size()]
		var beat := i % TONGUES.size() * 1.9 + floorf(float(i) / TONGUES.size()) * 0.5
		_flames[i].scale = Vector2(tongue[2], tongue[1] * (1.0 + 0.13 * sin(_time * 7.3 + beat) + 0.08 * sin(_time * 12.1 + beat * 2.3)))
		_flames[i].skew = 0.10 * sin(_time * 4.7 + beat) + 0.05 * sin(_time * 9.4 + beat)
	var flicker := 0.5 + 0.22 * sin(_time * 6.1) + 0.16 * sin(_time * 10.7 + 1.0) + 0.12 * sin(_time * 17.3)
	_glow.modulate.a = 0.16 + 0.16 * flicker
	_glow.scale = Vector2(2.7, 2.2) * (1.0 + 0.05 * flicker)
	# дыхание
	var breath := 0.5 + 0.5 * sin(_time * 1.9)
	for name in ["body", "arm_mug", "arm_rest"]:
		_parts[name].scale.y = 1.0 + (0.014 if name == "body" else 0.006) * breath
	var head: Node2D = _parts["head"]
	head.position = NECK + Vector2(0, -2.4 * breath - _brows * 2.0)
	head.rotation = _nod + 0.012 * sin(_time * 0.8)
	# нос, усы, брови
	var twitch := sin(_time * 42.0) * _sniff
	_shift("nose", Vector2(_push, -4.0 * _sniff), 0.0)
	_parts["nose"].scale = Vector2(1.0 + 0.05 * _sniff, 1.0 - 0.07 * _sniff)
	_shift("moustache", Vector2(_push * 0.6 + twitch * 1.6, -4.0 * _sniff), twitch * 0.05)
	_shift("brow_0", Vector2(0, -7.0 * _brows + 3.0 * _sniff), -0.08 * _brows)
	_shift("brow_1", Vector2(0, -7.0 * _brows + 3.0 * _sniff), 0.08 * _brows)
	# глаза
	_look = _look.lerp(_gaze, 1.0 - exp(-delta * 12.0))
	for i in 2:
		var pupil: Node2D = _parts["pupil_%d" % i]
		pupil.position = pupil.get_meta("home") + _look * 2.0
	_blink_in -= delta
	if _blink_in < -0.13:
		_blink_in = randf_range(1.8, 4.2)
	_parts["blink"].visible = _shut or _sniff > 0.6 or _blink_in < 0.0
	# муха молчит — значит, села
	var heard := _fly_sound.get_playback_position()
	var sits: bool = FLY_SITS.any(func(rest): return heard > rest[0] and heard < rest[1])
	_landed = move_toward(_landed, 1.0 if sits else 0.0, delta * 5.0)
	# облачко покачивается
	_cloud.position = Vector2(890, 172 + 2.5 * sin(_time * 1.6))
	if _parts["wipe_fore"].visible:
		_pose_arm()
	_air.queue_redraw()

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

func _shift(name: String, by: Vector2, turn: float) -> void:
	var part: Node2D = _parts[name]
	part.position = part.get_meta("home") + by
	part.rotation = turn

# ─── Сборка ──────────────────────────────────────────────────────────────────

func _picture(name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + name + ".png")
	sprite.centered = false
	sprite.scale = Vector2(0.5, 0.5)
	return sprite

# Часть вращается и тянется вокруг pivot. На экране встаёт туда, где нарисована
func _part(name: String, parent: Node2D, pivot: Vector2) -> Node2D:
	var node := Node2D.new()
	var picture := _picture(name)
	picture.position = SPOTS[name] - pivot
	node.position = pivot - parent.get_meta("pivot", Vector2.ZERO)
	node.set_meta("pivot", pivot)
	node.set_meta("home", node.position)
	node.add_child(picture)
	parent.add_child(node)
	_parts[name] = node
	return node
