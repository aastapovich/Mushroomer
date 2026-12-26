class_name HeroRig
extends Node2D
## Герой-грибник из отдельных частей: палка-ковырялка и корзина, которая и щит, и метатель
## шаров. Только внешний вид: позу берёт из того, что играет AnimationPlayer, поэтому управление и урон не меняются.
## Висит под AnimatedSprite2D (тот прозрачен) и наследует его размер и окраску.

const ART := "res://Assets/Player/Peasant/%s.png"
const PX := 0.125            # размер пикселя картинок: 8 px = 1 единица
const GROUND := 26.0         # земля
const HIP_Y := 11.2
const TORSO := 11.0
const LEG := 7.0
const ARM := 5.5
const SOLE := 9.0 - LEG      # толщина подошвы
const BLADE := 18.0
const BASKET := 0.72         # корзина в руке меньше нарисованной, при защите вырастает

# Точки крепления внутри картинок (те же числа, что в tools/hero/peasant_generator.py)
const PIVOTS := {
	"torso": Vector2(10, 14), "belt": Vector2(5, 2),
	"arm": Vector2(6, 4), "forearm": Vector2(6, 3), "thigh": Vector2(6, 3), "shin": Vector2(6, 3), "foot": Vector2(4, 3),
	"stick": Vector2(7, 7), "glow": Vector2(7, 7), "basket": Vector2(12, 3), "ball": Vector2(6, 6),
}
# Порядок рисования: от дальних частей к ближним
const ORDER := ["far_thigh:thigh", "far_shin:shin", "far_foot:foot", "far_arm:arm", "near_thigh:thigh", "near_shin:shin", "near_foot:foot",
	"torso", "belt", "basket", "ball", "far_forearm:forearm", "head", "stick", "glow", "near_arm:arm", "near_forearm:forearm"]

const REST_HAND := Vector2(5.5, 11.5)
const REST_STICK := -50.0
# Удары: время, кисть, угол палки, выпад вперёд
const STRIKES := {
	"Atack": [[0.0, REST_HAND, REST_STICK, 0.0], [0.16, Vector2(-5, -2), -140.0, -1.5], [0.28, Vector2(-6, -3), -165.0, -2.0],
		[0.35, Vector2(11, 3), -5.0, 3.0], [0.41, Vector2(9, 10), 40.0, 3.0], [0.6, REST_HAND, REST_STICK, 0.0]],
	"Atack1": [[0.0, Vector2(9, 10), 40.0, 1.0], [0.08, Vector2(2, 13), 95.0, 0.0], [0.15, Vector2(11, 5), 0.0, 3.0],
		[0.2, Vector2(8, -4), -70.0, 3.0], [0.3, REST_HAND, REST_STICK, 0.0]],
	"Atack2": [[0.0, REST_HAND, REST_STICK, 0.0], [0.12, Vector2(-5, -4), -170.0, -2.0], [0.2, Vector2(-2, -6), -130.0, 0.0],
		[0.27, Vector2(11, 2), 0.0, 5.0], [0.33, Vector2(8, 11), 60.0, 5.0], [0.55, Vector2(8, 11), 55.0, 4.0], [0.8, REST_HAND, REST_STICK, 0.0]],
	"Atack3": [[0.0, REST_HAND, REST_STICK, 0.0], [0.3, Vector2(3, -6), -90.0, -1.0], [0.56, Vector2(2, -7), -98.0, -1.5],
		[0.66, Vector2(11, 3), 0.0, 3.0], [0.9, Vector2(11, 3), 0.0, 3.0], [1.4, REST_HAND, REST_STICK, 0.0]],
	# Лазер: палка поднята к луне, шар растёт на её конце, потом удар в землю
	"Laser": [[0.0, REST_HAND, REST_STICK, 0.0], [0.24, Vector2(3, -5), -84.0, -0.5], [0.52, Vector2(2, -8), -96.0, -1.5], [0.64, Vector2(0, -9), -112.0, -2.5],
		[0.78, Vector2(10, 9), 42.0, 4.5], [1.08, Vector2(10, 9.5), 45.0, 4.5], [1.4, REST_HAND, REST_STICK, 0.0]],
}
# Бросок шара из корзины, как воды из ведра: время, середина корзины, её поворот, рука с палкой, выпад вперёд
const THROW := [[0.0, Vector2(7.5, 18.6), 0.0, REST_HAND, 0.0], [0.34, Vector2(-3, 17), 0.5, Vector2(-6, 8), -2.0],
	[0.56, Vector2(-5, 16), 0.65, Vector2(-7, 6), -2.6], [0.66, Vector2(14, 6), 1.2, Vector2(-5, 11), 3.5],
	[0.76, Vector2(17, 1.5), 1.8, Vector2(-6, 9), 4.0], [0.95, Vector2(16, 3.5), 1.6, Vector2(-5, 10), 3.0], [1.35, Vector2(7.5, 18.6), 0.0, REST_HAND, 0.0]]
const RELEASE := 0.66                                  # шар вылетел (bullet_damage в анимации Atack3)
const AIM := Vector2(20, 2)                            # откуда он вылетает
const TRAIL_WINDOWS := {"Atack": [0.28, 0.46], "Atack1": [0.08, 0.25], "Atack2": [0.2, 0.38]}

@export var sprite: AnimatedSprite2D
@export var player: AnimationPlayer

var face := HeroFace.new()   # голова из кусочков: взгляд, брови, рот
var phase: float = 0.0       # фаза шага
var throwing: bool = true    # «Atack3» — бросок шара из корзины, а не лазер (сообщает player.gd)
var stroll: float = -1.0     # сценка без физики: идёт с такой скоростью. -1 — скорость берётся у тела
var squash := Vector2.ONE    # сплющивание от удара (Juice.squash)
var whistle_left: float = 0.0  # свистит в костяной свисток
var _whistle := Sprite2D.new()
var _time: float = 0.0
var _parts := {}
var _anim: String = ""
var _anim_time: float = 0.0
var _since: float = 1.0      # сколько идёт новая анимация: руки переходят в неё плавно
var _hands := [REST_HAND, REST_STICK, Vector2(7.5, 10)]  # кисть, угол палки и рука с корзиной сейчас
var _hands_from := _hands
var _trail := Polygon2D.new()  # след палки
var _lift: float = 0.0       # насколько ветер относит пояс и корзину
var _closed: bool = false     # глаза закрыты
var _turn: float = 0.0       # поворот корзины: 0 — висит, -PI/2 — дном к врагу

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_parts["head"] = face
	for entry in ORDER:
		if entry == "head":
			add_child(face)
			continue
		var names: PackedStringArray = entry.split(":")
		var art: String = names[-1]
		var part := Sprite2D.new()
		part.texture = load(ART % art)
		part.centered = false
		part.offset = -PIVOTS[art] / PX
		part.scale = Vector2.ONE * PX
		if art in ["glow", "ball"]:
			part.material = glow
		elif names[0].begins_with("far_"):
			part.modulate = Color(0.7, 0.7, 0.75)  # дальние конечности темнее
		add_child(part)
		_parts[names[0]] = part
	add_child(_trail)
	_whistle.texture = BoneWhistle.ART
	_whistle.centered = false
	_whistle.offset = Vector2(-27, -74)   # тем концом, в который дуют
	_whistle.scale = Vector2.ONE * 0.042
	_whistle.visible = false
	add_child(_whistle)
	move_child(_whistle, _parts["near_forearm"].get_index())

## Ворона унесла шляпу — под ней растрёпанные волосы
func set_hat(on: bool) -> void:
	face.hat_on = on

## Где сидит шляпа
func hat_at() -> Vector2:
	return to_global(face.position + Vector2(0, -9).rotated(face.rotation))

## Поднести свисток ко рту
func blow(time: float = 1.0) -> void:
	whistle_left = time

func _process(delta: float) -> void:
	_time += delta
	whistle_left = maxf(whistle_left - delta, 0.0)
	_since += delta
	var body := owner as CharacterBody2D
	var speed := (absf(body.velocity.x) if stroll < 0.0 else stroll) / absf(sprite.global_scale.x) if body else 0.0
	phase += speed * delta / (_stride() * 4.0) * TAU
	var lift := clampf(speed * 0.008, 0.0, 0.7)
	if body and stroll < 0.0 and not body.is_on_floor() and _anim != "Idle":
		lift = 1.1
	_lift = lerpf(_lift, lift, minf(delta * 8.0, 1.0))
	scale = Vector2(-1.0 if sprite.flip_h else 1.0, 1.0) * squash
	position.y = GROUND * (1.0 - squash.y)  # ноги остаются на земле
	_turn = lerpf(_turn, -PI / 2.0 if _anim == "Block" else 0.0, minf(delta * 22.0, 1.0))
	face.feel(delta, body, _anim, _closed)
	pose()

# Половина шага
func _stride() -> float:
	return 8.5 if _anim == "Run" else 5.5

func pose() -> void:
	if player.is_playing():
		if _anim != player.current_animation:
			_anim = player.current_animation
			_since = 0.0
			_hands_from = _hands
		_anim_time = player.current_animation_position
	var anim := _anim        # доигравшая анимация остаётся на последнем кадре
	var t := _anim_time
	var breath := sin(_time * 2.6)
	var hip := Vector2(0, HIP_Y + breath * 0.2)
	var lean := 0.04         # наклон туловища, + вперёд
	var nod := breath * 0.03
	var hand := REST_HAND + Vector2(0, breath * 0.4)
	var stick := REST_STICK
	var basket := Vector2(7.5, 10.0 + breath * 0.3)
	var near_foot := Vector2(2.5, GROUND)
	var far_foot := Vector2(-2.5, GROUND)
	var glow := 0.0           # свет вокруг палки: только когда герой колдует
	var fall := 0.0
	var loose := 0.0          # ступни не стоят на земле, а смотрят вдоль голени
	var heave := 0.0          # 1.0 — корзиной размахнулись: рука держит её под дно, а не за дужку
	var pail := Vector2.ZERO  # где при этом дужка
	var size := BASKET
	var shut := false         # глаза закрыты самой анимацией, моргает лицо само

	match anim:
		"Idle":
			nod += face.nod
			# изготовился: палка отведена, ноги шире
			var ready := face.stance
			lean += 0.13 * ready
			hip += Vector2(1.2, 0.9) * ready
			hand = hand.lerp(Vector2(1.5, 8.5), ready)
			stick = lerpf(stick, -112.0, ready)
			near_foot.x += 2.0 * ready
			far_foot.x -= 2.5 * ready
			# мало здоровья: согнулся, опёрся на палку и тяжело дышит
			var weary := face.weary * (1.0 - ready)
			lean += (0.24 + 0.05 * face.breath) * weary
			nod += (-0.06 + 0.05 * face.breath) * weary
			hip += Vector2(-1.0, 1.5 - 0.7 * face.breath) * weary
			hand = hand.lerp(Vector2(10.0, 11.5 - 0.3 * face.breath), weary)
			stick = lerpf(stick, 52.0, weary)
			basket.y += 3.0 * weary
			# победа: подпрыгивает с поднятой палкой
			hip.y -= 3.4 * face.hop
			near_foot += Vector2(1.5, -4.2) * face.hop
			far_foot += Vector2(-1.5, -4.2) * face.hop
			hand = hand.lerp(Vector2(-10.5, -3.5), face.raised)
			stick = lerpf(stick, -112.0 + sin(_time * 12.0) * 8.0, face.raised)
			basket += Vector2(0.5, -3.0) * face.peek
		"Walk", "Run":
			var running := anim == "Run"
			near_foot = _step(phase, running)
			far_foot = _step(phase + PI, running)
			hip.y += -absf(sin(phase)) * 1.1 + (1.2 if running else 0.6)
			lean = 0.3 if running else 0.1 + 0.12 * face.weary   # еле идёт
			nod = -lean * 0.5
			var swing := sin(phase) * (4.0 if running else 2.5)
			hand += Vector2(-swing, 0)
			stick += swing * 3.0
			if running:  # палка на плече
				hand = Vector2(2.0 - swing * 0.5, 7.5)
				stick = -146.0 + swing * 1.5
			basket += Vector2(swing * 0.6 + (1.5 if running else 0.0), -1.0 if running else 0.0)
		"Fall", "Jump":
			hip.y -= 1.0
			near_foot = Vector2(5, GROUND - 5.0)
			far_foot = Vector2(-5, GROUND - 2.0)
			hand = Vector2(-4, 1)
			stick = -120.0
			basket = Vector2(9, 5)
			lean = 0.12
		"Atack", "Atack1", "Atack2", "Atack3":
			var key := _strike(anim if anim != "Atack3" or throwing else "Laser", t)
			var lunge: float = key[2]
			hand = key[0]
			stick = key[1]
			hip += Vector2(lunge, absf(lunge) * 0.25)
			lean = lunge * 0.06
			nod = -lean * 0.6
			near_foot.x += maxf(lunge, 0.0) * 1.5
			far_foot.x -= maxf(lunge, 0.0) * 0.8
			basket.x -= maxf(lunge, 0.0) * 1.8
			if anim == "Atack3" and throwing:
				key = _between(THROW, t)
				pail = key[0]
				_turn = key[1]
				hand = key[2]
				stick = lerpf(REST_STICK, -150.0, smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(1.0, 1.35, t)))
				heave = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(1.1, 1.35, t))
				size = lerpf(BASKET, 0.86, heave)
				pail += Vector2(0, -12.0 * size).rotated(_turn)  # от середины к дужке
				basket = pail.lerp(key[0] + Vector2(0, 3.0).rotated(_turn), heave)  # рука подхватывает дно
				hip = Vector2(key[3], HIP_Y + breath * 0.2 + absf(key[3]) * 0.3)
				lean = key[3] * 0.06
				nod = -lean * 0.6
				near_foot = Vector2(2.5 - maxf(key[3], 0.0) * 1.6, GROUND)
				far_foot = Vector2(-2.5 + maxf(key[3], 0.0) * 2.8, GROUND)
			elif anim == "Atack3":  # палка копит свет и бьёт шаром в землю
				glow = smoothstep(0.05, 0.55, t) * 1.8 - smoothstep(0.66, 1.1, t) * 1.8
		"Round":   # круговой: присел, палка вытянута; остальное прячет дымка (round_strike.gd)
			var low := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.24, 0.34, t))
			hip += Vector2(0.5, 2.6) * low
			lean = lerpf(lean, 0.2, low)
			nod = -0.12 * low
			hand = hand.lerp(Vector2(11.5, 6.5), low)
			stick = lerpf(stick, 7.0, low)
			near_foot.x += 5.0 * low
			far_foot.x -= 5.0 * low
			basket = basket.lerp(Vector2(-7.5, 6.0), low)
		"Block":
			hip.y += 2.2
			lean = 0.16
			basket = Vector2(6.5, 5.0)
			hand = Vector2(-4, 10)
			stick = -115.0
			near_foot.x += 2.5
			far_foot.x -= 2.5
		"Slide":
			var low := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.65, 0.8, t))
			hip += Vector2(-3.0, 7.0) * low
			lean = -0.75 * low
			loose = low * 0.5
			nod = 0.5 * low
			near_foot = near_foot.lerp(Vector2(11, GROUND), low)
			far_foot = far_foot.lerp(Vector2(5, GROUND), low)
			hand = hand.lerp(Vector2(-10, 15), low)
			stick = lerpf(stick, -165.0, low)
			basket = basket.lerp(Vector2(4, 13), low)
		"Damage":
			var hit := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.25, 0.4, t))
			lean = -0.4 * hit
			nod = -0.3 * hit
			hip.x -= 2.0 * hit
			hand = hand.lerp(Vector2(-9, 5), hit)   # палку отбросило назад: лицо видно
			stick = lerpf(stick, -168.0, hit)
			basket += Vector2(1, -5) * hit
		"Death":
			fall = smoothstep(0.1, 0.8, t)
			hip = hip.lerp(Vector2(1, GROUND - 5.0), fall)
			lean = -1.5 * fall
			loose = fall
			nod = -0.1 * fall
			near_foot = near_foot.lerp(Vector2(13, GROUND), fall)
			far_foot = far_foot.lerp(Vector2(12, GROUND - 0.5), fall)
			hand = hand.lerp(Vector2(-14, GROUND - 2.0), fall)
			stick = lerpf(stick, -178.0, fall)
			basket = basket.lerp(Vector2(13, GROUND - 6.0), fall)
			shut = fall > 0.5

	var blowing := smoothstep(0.0, 0.15, whistle_left) if anim in ["Idle", "Walk", "Run"] else 0.0
	hand = hand.lerp(Vector2(8.5, 3.0), blowing)
	stick = lerpf(stick, -58.0, blowing)
	nod -= 0.12 * blowing

	var k := smoothstep(0.0, 0.08, _since)
	hand = _hands_from[0].lerp(hand, k)
	stick = lerpf(_hands_from[1], stick, k)
	basket = _hands_from[2].lerp(basket, k)
	_hands = [hand, stick, basket]

	var up := Vector2.UP.rotated(lean)
	var shoulder := hip + up * (TORSO - 1.6)
	var head := hip + up * TORSO + up.rotated(nod) * 4.0 + Vector2(0.6, 0)
	_bone("torso", hip, lean)
	_bone("belt", hip + Vector2(2.6, -0.3).rotated(lean), _lift * 0.9 + sin(_time * 3.2) * (0.05 + _lift * 0.15) - fall * 1.3)
	_bone("head", head, lean * 0.4 + nod - fall * 0.5)
	_closed = shut or blowing > 0.5
	_whistle.visible = blowing > 0.5
	_whistle.position = head + Vector2(4.8, 1.5)
	_whistle.rotation = -0.12 + sin(_time * 30.0) * 0.02
	_limb("far_thigh", "far_shin", hip + Vector2(-1.2, 0), far_foot - Vector2(0, SOLE), LEG, -1.0)
	_limb("near_thigh", "near_shin", hip + Vector2(1.2, 0), near_foot - Vector2(0, SOLE), LEG, -1.0)
	_sole("far", loose)
	_sole("near", loose)
	_limb("far_arm", "far_forearm", shoulder + Vector2(1.5, 0), basket, ARM, 1.0)
	_limb("near_arm", "near_forearm", shoulder + Vector2(-1.5, 0.3), hand, ARM, 1.0)
	# Корзина висит на дужке и качается от шага, при защите прикрывает героя дном
	var raised := clampf(-_turn / (PI / 2.0), 0.0, 1.0)
	var held := _grip("far_forearm").lerp(pail, heave)
	var angle := _turn - fall * 1.5 + (1.0 - maxf(raised, heave)) * (_lift * 0.35 + sin(_time * 3.0) * 0.04 + sin(phase) * _lift * 0.25)
	size = lerpf(size, 0.95, raised)
	_bone("basket", held, angle)
	_parts["basket"].scale = Vector2.ONE * PX * size
	# Шар разгорается над краем корзины, пока герой замахивается
	_parts["ball"].visible = heave > 0.0 and t < RELEASE
	_parts["ball"].scale = Vector2.ONE * PX * (0.3 + smoothstep(0.1, 0.55, t) * 0.9 + sin(_time * 40.0) * 0.07)
	_bone("ball", held + Vector2(0, 2.5 * size).rotated(angle), 0.0)
	var grip := _grip("near_forearm")
	_bone("stick", grip, deg_to_rad(stick))
	_bone("glow", grip, deg_to_rad(stick))
	_parts["glow"].modulate = Color(1, 1, 1, clampf(glow, 0.0, 1.0))
	_update_trail(anim, t)

## Конец палки на карте
func stick_tip() -> Vector2:
	var stick: Sprite2D = _parts["stick"]
	return to_global(stick.position + Vector2.from_angle(stick.rotation) * BLADE)

# Где на самом деле кисть: рука может не дотянуться до заданной точки
func _grip(forearm: String) -> Vector2:
	var fore: Sprite2D = _parts[forearm]
	return fore.position + Vector2(0, ARM + 0.4).rotated(fore.rotation)

# След: веер между недавними положениями палки, гаснет к хвосту
func _update_trail(anim: String, t: float) -> void:
	var window: Array = TRAIL_WINDOWS.get(anim, [0.0, 0.0])
	_trail.visible = t > window[0] and t < window[1]
	if not _trail.visible:
		return
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var outer_colors := PackedColorArray()
	var inner_colors := PackedColorArray()
	var quads := []
	var fade := 1.0 - smoothstep(window[1] - 0.06, window[1], t)
	for i in 10:
		var key := _strike(anim, maxf(t - i * 0.009, window[0]))
		var dir := Vector2.from_angle(deg_to_rad(key[1]))
		outer.append(key[0] + dir * BLADE)
		inner.append(key[0] + dir * BLADE * 0.45)
		var alpha := (1.0 - i / 9.0) * 0.75 * fade
		outer_colors.append(Color(1.0, 0.96, 0.82, alpha))
		inner_colors.append(Color(0.95, 0.75, 0.4, alpha * 0.25))
		if i < 9:
			quads.append(PackedInt32Array([i, i + 1, i + 11, i + 10]))
	_trail.polygon = outer + inner
	_trail.vertex_colors = outer_colors + inner_colors
	_trail.polygons = quads

func _step(p: float, running: bool) -> Vector2:
	return Vector2(cos(p) * _stride(), GROUND - maxf(0.0, -sin(p)) * (6.0 if running else 3.0))

# Кисть, угол палки и выпад в момент t
func _strike(anim: String, t: float) -> Array:
	return _between(STRIKES[anim], t)

# Плавный переход между ключами [время, значения...]
func _between(keys: Array, t: float) -> Array:
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var k := smoothstep(keys[i - 1][0], keys[i][0], t)
			return range(1, keys[i].size()).map(func(n): return lerp(keys[i - 1][n], keys[i][n], k))
	return keys[-1].slice(1)

# Ступня на земле стоит ровно, в воздухе поворачивается вслед за голенью
func _sole(side: String, loose: float) -> void:
	var shin: Sprite2D = _parts[side + "_shin"]
	var at := shin.position + Vector2(0, LEG).rotated(shin.rotation)
	var lifted := clampf((GROUND - SOLE - at.y) / 5.0, 0.0, 0.8)
	_bone(side + "_foot", at, shin.rotation * maxf(lifted, loose))

func _bone(part: String, at: Vector2, angle: float) -> void:
	_parts[part].position = at
	_parts[part].rotation = angle

# Двухзвенная конечность из равных звеньев: сгиб находится по теореме косинусов
func _limb(upper: String, lower: String, from: Vector2, to: Vector2, length: float, bend: float) -> void:
	var dir := to - from
	var d := clampf(dir.length(), 0.01, length * 2.0 - 0.01)
	var angle := dir.angle() + acos(d / (2.0 * length)) * bend
	var joint := from + Vector2.from_angle(angle) * length
	_bone(upper, from, angle - PI / 2.0)
	_bone(lower, joint, (from + dir.normalized() * d - joint).angle() - PI / 2.0)
