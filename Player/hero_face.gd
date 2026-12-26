class_name HeroFace
extends Node2D
## Лицо Лукьяна в игре. Само замечает врага, удар, усталость, находку и победу; hero_rig.gd берёт отсюда ещё и позу.
## Только внешний вид: ни скорость, ни урон от лица не зависят. В сценках (puppet, двор дома) чувство называет сама сценка: express().
## Куски рисует tools/hero/face_generator.py, проба с крупным лицом — tools/hero/mimic_design.py. Ноль — середина лица, смотрит вправо.

const ART := "res://Assets/Player/Peasant/Face/%s.png"
const HAT := preload("res://Assets/Player/Peasant/hat.png")
const PX := 0.125
const PIVOT := Vector2(12, 17)
const EYES := [Vector2(2.1, -1.6), Vector2(4.9, -1.6)]
const BROWS := [Vector2(1.9, -3.2), Vector2(5.05, -3.2)]
const MOUTH := Vector2(3.7, 2.5)

# Кого и с какого расстояния замечает
const SEES := {"skeletons": 300.0, "bosses": 420.0, "spiders": 220.0, "mushrooms": 190.0, "kikimoras": 260.0, "crows": 230.0}
const LOOK_EVERY := 0.15       # как часто осматривается
const CALM_AFTER := 6.0        # столько никого не видел — следующему врагу снова удивится
const WEAK := 0.3              # меньше этой доли здоровья — устал
const RARE_SEES := 240.0       # с такого расстояния видит алмаз
const JOY := 1.1               # сколько радуется находке
const JOY_REST := 9.0          # и не чаще
const WIN := 2.6               # сколько ликует после победы
const BORED_FIRST := 9.0       # столько стоит без дела, прежде чем заскучать
const BORED_AGAIN := Vector2(24, 40)
const GAME_TRICKS := ["yawn", "basket", "around", "glance"]
const MENU_TRICKS := ["glance", "glance", "squint", "around", "basket", "glance", "squint", "yawn"]   # в меню — по очереди
const MENU_REST := Vector2(1.8, 4.0)
const TRICKS := {"yawn": 5.0, "basket": 3.6, "around": 3.4, "glance": 3.2, "squint": 3.0}   # чем занимается от скуки и сколько это длится

# Чувства для сценок. Числа — как в _choose(): лицо, веки (lids), закрытые глаза (shut), поза (nod, hop, raised, weary)
const MOODS := {
	"tired": {"look": Vector2(0.35, 0.5), "angry": -0.8, "lift": 0.25, "smile": -0.4, "lids": "lids_tired", "weary": 0.35},
	"listen": {"look": Vector2(0.35, -0.95), "turn": 0.3, "lift": 0.6, "smile": 0.6, "nod": -0.14},   # птица поёт
	"wistful": {"look": Vector2(0.9, -0.2), "turn": 0.35, "angry": -0.75, "lift": 0.45, "smile": 0.4},
	"sad": {"look": Vector2(0.7, 0.3), "turn": 0.3, "angry": -1.0, "lift": 0.35, "smile": -0.6, "nod": 0.08},
	"follow": {"look": Vector2(0.9, -0.3), "turn": 0.4, "wide": 0.5, "lift": 0.6, "open": 0.22},      # следит глазами
	"scared": {"look": Vector2(0.95, 0.0), "turn": 0.3, "wide": 1.0, "angry": -0.8, "lift": 1.0, "open": 0.75},
	"awe": {"look": Vector2(0.9, -0.5), "turn": 0.4, "wide": 0.95, "lift": 1.0, "open": 0.6},
	"joy": {"smile": 1.0, "open": 0.95, "lift": 0.7, "blush": 0.8, "shut": "happy", "raised": 1.0},
	"glad": {"look": Vector2(0.8, -0.1), "turn": 0.35, "lift": 0.6, "smile": 0.9, "blush": 0.5},
	"wary": {"look": Vector2(0.95, 0.0), "turn": 0.5, "wide": 0.35, "angry": -0.45, "lift": 0.4, "smile": -0.5},
	"call": {"look": Vector2(0.95, -0.1), "turn": 0.5, "wide": 0.4, "lift": 0.7, "open": 0.9},        # кричит вслед
	"cross": {"look": Vector2(0.95, 0.1), "turn": 0.5, "angry": 1.0, "smile": -0.9, "teeth": 0.8, "lids": "lids_angry"},
}

# Поза: насколько каждое чувство видно в теле, 0..1. Берёт hero_rig.gd, когда герой стоит
var stance: float = 0.0        # изготовился к бою
var weary: float = 0.0         # опирается на палку
var breath: float = 0.0        # тяжёлый вдох, 0..1
var nod: float = 0.0           # качает головой
var hop: float = 0.0           # подпрыгивает от радости
var raised: float = 0.0        # палка поднята
var peek: float = 0.0          # подтянул корзину и заглядывает
var hat_on: bool = true
var mood: String = ""          # что велела чувствовать сценка (MOODS)
var stare := Vector2.INF       # и куда при этом глядеть; INF — как в MOODS
var in_menu: bool = false      # стоит в меню: поглядывает на нас и на гриб почти без отдыха

# Лицо: что сейчас и к чему идёт
var _now := {"look": Vector2(0.25, 0.1), "turn": 0.0, "wide": 0.0, "angry": 0.0, "lift": 0.0, "open": 0.0, "teeth": 0.0, "smile": 0.0, "blush": 0.0}
var _hat := Vector2.ZERO       # шапка: подскочила и наклонилась
var _shut: String = ""         # какие глаза закрыты
var _still: float = 0.0        # как давно стоит, 0..1: поза входит плавно
var _time: float = 0.0
var _scan: float = 0.0
var _foe: Node2D = null
var _foe_since: float = 100.0  # сколько видит врага
var _foe_gone: float = 100.0   # сколько не видит
var _ouch: float = 100.0       # сколько прошло после удара
var _joy: float = 100.0
var _win: float = 100.0
var _prize: Node2D = null
var _mood_time: float = 0.0
var _idle: float = 0.0
var _bored_at: float = BORED_FIRST
var _trick: String = ""
var _trick_time: float = 0.0
var _trick_number: int = 0
var _anim: String = ""
var _parts := {}
static var _art := {}          # картинки загружаются один раз
var _front := Node2D.new()     # то, что сдвигается, когда голова поворачивается

func _init() -> void:
	if _art.is_empty():
		for name in ["back", "tufts", "beard", "blush", "mouth_calm", "mouth_open", "mouth_laugh", "mouth_teeth", "moustache_calm", "moustache_up", "moustache_down",
				"white_near", "white_far", "pupil_near", "pupil_far", "lids_tired", "lids_angry", "shut_sleep", "shut_happy", "shut_wince", "shut_wink", "nose", "brow_near", "brow_far", "drop"]:
			_art[name] = load(ART % name)
	for name in ["back", "blush"]:
		_add(name, self)
	add_child(_front)
	_add("beard", _front, Vector2(2.5, 1.5))
	_add("mouth", _front, MOUTH, "mouth_calm")
	_add("moustache", _front, Vector2.ZERO, "moustache_calm")
	for i in 2:
		_add("white_" + ["near", "far"][i], _front, EYES[i])
	for i in 2:
		_add("pupil_" + ["near", "far"][i], _front, EYES[i])
	_add("lids", _front, Vector2.ZERO, "lids_tired")
	_add("shut", _front, Vector2.ZERO, "shut_sleep")
	_add("nose", _front)
	for i in 2:
		_add("brow_" + ["near", "far"][i], _front, BROWS[i])
	_add("tufts", self)
	var hat := Sprite2D.new()
	hat.texture = HAT
	hat.centered = false
	hat.offset = -(Vector2(9, 15.5) + Vector2(0, -5)) / PX
	hat.scale = Vector2.ONE * PX
	_parts["hat"] = hat
	add_child(hat)
	_add("drop", self)
	_apply(true)

func _add(part: String, parent: Node, centre := Vector2.ZERO, art := part) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = _art[art]
	sprite.centered = false
	sprite.offset = -(PIVOT + centre) / PX
	sprite.position = centre
	sprite.scale = Vector2.ONE * PX
	sprite.set_meta("home", centre)
	_parts[part] = sprite
	parent.add_child(sprite)

## Редкая находка: алмаз, сердечко
func cheer() -> void:
	if _joy > JOY_REST:
		_joy = 0.0

## Осада отбита, Король пал
func triumph() -> void:
	_win = 0.0

## Чувство для сценки. "" — спокоен. Когда игрок снова управляет героем, пропадает само
func express(what: String, look: Vector2 = Vector2.INF) -> void:
	if mood != what:
		_mood_time = 0.0
	mood = what
	stare = look

# ─── Что чувствует ───────────────────────────────────────────────────────────

## Раз в кадр. closed — глаза закрыты самой анимацией: гибель, свисток
func feel(delta: float, body: Node2D, anim: String, closed: bool) -> void:
	_time += delta
	var free: bool = body != null and "health" in body and not body.puppet and body.alive
	if anim == "Damage" and _anim != "Damage":
		_ouch = 0.0
	_anim = anim
	_still = move_toward(_still, 1.0, delta * 4.0) if anim == "Idle" else 0.0
	_ouch += delta
	_joy += delta
	_win += delta
	_mood_time += delta
	if free:
		mood = ""
	_scan -= delta
	if _scan <= 0.0:
		_scan = LOOK_EVERY
		_foe = _nearest_foe(body) if free else null
		_prize = _nearest_prize(body) if free and _foe == null else null
	if not is_instance_valid(_foe):
		_foe = null
	if _foe:
		_foe_since = 0.0 if _foe_gone > CALM_AFTER else _foe_since + delta
		_foe_gone = 0.0
	else:
		_foe_gone += delta
	var weak: bool = free and body.health <= body.max_health * (WEAK if weary == 0.0 else WEAK + 0.06)
	_be_bored(delta, in_menu or free and anim == "Idle" and _foe == null and not weak and _win > WIN and body.dazed_left <= 0.0 and body.held_left <= 0.0)
	_choose(delta, body, free, weak, closed)

func _nearest_foe(body: Node2D) -> Node2D:
	var best: Node2D = null
	var gap := INF
	for group in SEES:
		for mob in get_tree().get_nodes_in_group(group):
			if mob.get("alive") == false:
				continue
			var way: Vector2 = mob.global_position - body.global_position
			var far := absf(way.x)
			if far < SEES[group] and absf(way.y) < 330.0 and far < gap:
				gap = far
				best = mob
	return best

func _nearest_prize(body: Node2D) -> Node2D:
	for piece in get_tree().get_nodes_in_group("loot"):
		if piece is Diamond and not piece._gone and piece.global_position.distance_to(body.global_position) < RARE_SEES:
			return piece
	return null

func _be_bored(delta: float, idle: bool) -> void:
	if not idle:
		_idle = 0.0
		_bored_at = BORED_FIRST
		_trick = ""
		return
	_idle += delta
	if _trick != "":
		_trick_time += delta
		if _trick_time > TRICKS[_trick]:
			_trick = ""
			var rest := MENU_REST if in_menu else BORED_AGAIN
			_bored_at = _idle + randf_range(rest.x, rest.y)
	elif _idle > (minf(_bored_at, MENU_REST.x) if in_menu and _trick_number == 0 else _bored_at):
		_trick = MENU_TRICKS[_trick_number % MENU_TRICKS.size()] if in_menu else GAME_TRICKS.pick_random()
		_trick_number += 1
		_trick_time = 0.0

# Куда смотреть, чтобы видеть это: в сторону, куда повёрнут герой, икс больше нуля
func _towards(thing: Node2D) -> Vector2:
	var way := thing.global_position - global_position
	way.x *= signf(global_transform.x.x) if global_transform.x.x != 0.0 else 1.0
	return way

func _choose(delta: float, body: Node2D, free: bool, weak: bool, closed: bool) -> void:
	var want := {"look": Vector2(0.25, 0.1), "turn": 0.0, "wide": 0.0, "angry": 0.0, "lift": 0.0, "open": 0.0, "teeth": 0.0, "smile": 0.0, "blush": 0.0}
	var pose := {"stance": 0.0, "weary": 0.0, "nod": 0.0, "hop": 0.0, "raised": 0.0, "peek": 0.0}
	var lids := ""
	var quick := 14.0
	_hat = Vector2.ZERO
	_shut = "sleep" if closed or fmod(_time, 3.7) < 0.12 else ""
	breath = 0.5 + 0.5 * sin(_time * 5.2)
	if _win < WIN and free:
		want.merge({"smile": 1.0, "open": 0.95, "lift": 0.7, "blush": 0.8}, true)
		_shut = "happy"
		pose.hop = absf(sin(_win * 6.2)) if _win < 1.52 else 0.0
		pose.raised = 1.0
		_hat = Vector2(2.4, -7.0) * pose.hop * _still
	elif _ouch < 0.4:
		want.merge({"angry": 0.7, "teeth": 1.0, "smile": -0.9, "turn": -0.4}, true)
		_shut = "wince"
		_hat = Vector2(2.6, -13.0) * sin(clampf(_ouch / 0.36, 0.0, 1.0) * PI)
		quick = 40.0
	elif _ouch < 0.75:       # приоткрыл один глаз
		want.merge({"angry": -0.6, "teeth": 0.8, "smile": -0.5, "look": Vector2(0.8, 0.1)}, true)
		_shut = "wink"
	elif mood != "":
		lids = _act_mood(want, pose)
		quick = 26.0 if mood == "scared" else 9.0
	elif _foe:
		var way := _towards(_foe)
		var ahead := way.x > 0.0
		want.look = Vector2(0.95 if ahead else -0.95, clampf(way.y / 160.0, -0.9, 0.25))
		want.turn = 0.45 if ahead else -0.7
		if _foe_since < 0.35:
			want.merge({"wide": 1.0, "lift": 0.9, "angry": -0.4}, true)
			_shut = ""
			quick = 30.0
		else:
			want.merge({"angry": 1.0, "smile": -0.9, "teeth": 1.0 if absf(way.x) < 110.0 else 0.0}, true)
			lids = "lids_angry"
			pose.stance = 1.0 if ahead else 0.0
		if weak:
			want.blush = 0.6
	elif weak:
		want.merge({"look": Vector2(0.2, 0.55), "angry": -0.95, "lift": 0.35, "smile": -0.35, "open": 0.28 + 0.42 * breath, "blush": 0.75}, true)
		lids = "lids_tired"
		pose.weary = 1.0
	elif free and body.dazed_left > 0.0:
		want.merge({"wide": 0.8, "open": 0.3, "lift": 0.6}, true)
	elif _joy < JOY:
		want.merge({"smile": 1.0, "open": 0.8, "lift": 0.6, "blush": 0.8}, true)
		_shut = "happy"
		pose.nod = sin(_joy * 13.0) * 0.05
	elif is_instance_valid(_prize) and _joy > JOY_REST:
		var way := _towards(_prize).normalized()
		want.merge({"look": way, "turn": 0.4 if way.x > 0.0 else -0.6, "wide": 0.8, "lift": 0.7, "smile": 0.5}, true)
	elif _trick != "":
		lids = _do_trick(want, pose)
	if closed:
		_shut = "sleep"
	for key in want:
		_now[key] = lerp(_now[key], want[key], 1.0 - exp(-delta * quick))
	var ease_in := 1.0 - exp(-delta * 9.0)
	stance = lerpf(stance, pose.stance, ease_in) * _still
	weary = lerpf(weary, pose.weary, 1.0 - exp(-delta * 4.0))
	if weary < 0.01 and pose.weary == 0.0:
		weary = 0.0
	nod = lerpf(nod, pose.nod, ease_in)
	hop = pose.hop * _still
	raised = lerpf(raised, pose.raised, ease_in) * _still
	peek = lerpf(peek, pose.peek, ease_in) * _still
	if lids != "":
		_parts["lids"].texture = _art[lids]
	_parts["lids"].visible = lids != "" and _shut in ["", "wink"] and _now.wide < 0.3
	_apply(false)

# Чувство из сценки. Возвращает веки
func _act_mood(want: Dictionary, pose: Dictionary) -> String:
	var feeling: Dictionary = MOODS[mood]
	for key in feeling:
		if want.has(key):
			want[key] = feeling[key]
		elif pose.has(key):
			pose[key] = feeling[key]
	if stare != Vector2.INF:
		want.look = stare
		want.turn = 0.45 if stare.x > 0.0 else -0.7
	if feeling.has("shut"):
		_shut = feeling.shut
	if mood == "joy":              # трижды подпрыгнул, шапка следом
		pose.hop = absf(sin(_mood_time * 6.2)) if _mood_time < 1.52 else 0.0
		_hat = Vector2(2.4, -7.0) * pose.hop * _still
	elif mood == "scared":         # шапка подскочила
		_hat = Vector2(3.0, -9.0) * sin(clampf(_mood_time / 0.36, 0.0, 1.0) * PI)
	return feeling.get("lids", "")

# От скуки. Возвращает веки
func _do_trick(want: Dictionary, pose: Dictionary) -> String:
	var t := _trick_time
	match _trick:
		"yawn":          # поглядел вверх, зевнул, покосился на нас
			if t < 1.0:
				want.look = Vector2(-0.4, -0.95)
			elif t < 1.9:
				want.merge({"look": Vector2(-0.9, 0.15), "turn": -0.6}, true)
				return "lids_tired"
			elif t < 3.6:
				var yawn := smoothstep(1.9, 2.5, t) * (1.0 - smoothstep(3.2, 3.6, t))
				want.merge({"open": 1.15 * yawn, "lift": yawn, "angry": -0.55 * yawn}, true)
				pose.nod = -0.24 * yawn
				if yawn > 0.5:
					_shut = "sleep"
			elif t < 4.7:
				want.merge({"look": Vector2(-0.6, 0.1), "turn": -0.6, "lift": 0.6, "smile": 0.7}, true)
		"basket":        # заглянул в корзину: грибы на месте
			var k := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(3.0, 3.5, t))
			want.merge({"look": Vector2(0.45, 0.95), "turn": 0.4, "lift": 0.3, "smile": 0.8 if t > 1.2 else 0.0}, true)
			pose.peek = k
			pose.nod = 0.2 * k + (sin((t - 1.2) * 8.0) * 0.05 if t > 1.2 and t < 2.4 else 0.0)
		"around":        # огляделся
			want.look = Vector2(-0.95, 0.0) if t < 1.5 else Vector2(0.95, -0.1)
			want.turn = -0.75 if t < 1.5 else 0.5
			want.lift = 0.3
		"glance":        # покосился на нас и улыбнулся
			if t < 2.8:
				want.merge({"look": Vector2(-0.6, 0.1), "turn": -0.7, "lift": 0.65 if t > 0.4 else 0.0, "smile": 0.7 if t > 0.7 else 0.0}, true)
				pose.nod = -0.06
		"squint":        # с подозрением глядит на того, кто напротив
			if t < 2.6:
				want.merge({"look": Vector2(0.95, 0.1), "turn": 0.5, "angry": 0.7, "smile": -0.5}, true)
				pose.nod = 0.07
				return "lids_angry"
	return ""

# ─── Как это выглядит ────────────────────────────────────────────────────────

func _apply(first: bool) -> void:
	var up: float = _now.open * 0.35 + maxf(_now.smile, 0.0) * 0.3 + _now.teeth * 0.4
	_front.position.x = _now.turn * 0.65
	_parts["back"].position.x = -_now.turn * 0.12
	_parts["blush"].modulate.a = _now.blush
	_parts["beard"].scale.y = PX * (1.0 + (_now.open * 1.9 + _now.teeth * 0.45) / 8.3)
	var mouth: String = "mouth_calm"
	if _now.open > 0.12:
		mouth = "mouth_laugh" if _now.smile > 0.45 else "mouth_open"
	elif _now.teeth > 0.3:
		mouth = "mouth_teeth"
	var tall: float = 1.0 if mouth == "mouth_calm" else 0.25 + 0.75 * (_now.teeth if mouth == "mouth_teeth" else _now.open)
	_parts["mouth"].scale = Vector2(1.0, tall) * PX
	_parts["moustache"].position.y = -up
	_dress("mouth", mouth)
	_dress("moustache", "moustache_up" if _now.smile > 0.35 else "moustache_down" if _now.smile < -0.45 else "moustache_calm")
	for i in 2:
		var side: String = ["near", "far"][i]
		var open := _shut == "" or _shut == "wink" and i == 1
		var white: Sprite2D = _parts["white_" + side]
		white.visible = open
		white.scale = Vector2.ONE * PX * (1.0 + _now.wide * 0.42)
		white.position = EYES[i] + Vector2(0, -_now.wide * 0.15)
		var pupil: Sprite2D = _parts["pupil_" + side]
		pupil.visible = open
		pupil.position = white.position + _now.look * Vector2(0.52 if i == 0 else 0.41, 0.63) * (1.0 + _now.wide * 0.42)
		# брови: сердятся — внутренним концом вниз, жалуются — вверх
		var brow: Sprite2D = _parts["brow_" + side]
		brow.position = BROWS[i] + Vector2(0, -_now.lift * 0.75 - _now.wide * 0.35 + _now.angry * (0.3 if _now.angry > 0.0 else 0.0))
		brow.rotation = _now.angry * 0.42 * (1.0 if i == 0 else -1.0)
		brow.scale = Vector2(1.0, 1.0 + absf(_now.angry) * 0.12) * PX
	_parts["shut"].visible = _shut != ""
	if _shut != "":
		_dress("shut", "shut_" + _shut)
	_parts["hat"].visible = hat_on
	_parts["hat"].position = Vector2(0, -5.0 - _hat.x)
	_parts["hat"].rotation_degrees = _hat.y
	_parts["tufts"].visible = not hat_on or _hat.x > 0.6
	# капля пота сползает по виску
	var fall := fmod(_time * 0.75, 1.0)
	var size := 1.15 * smoothstep(0.0, 0.2, fall) * (1.0 - smoothstep(0.85, 1.0, fall)) * smoothstep(0.4, 0.8, weary)
	_parts["drop"].visible = size > 0.05
	_parts["drop"].position = Vector2(-0.3 - fall * 0.3, -3.4 + fall * 5.5)
	_parts["drop"].scale = Vector2.ONE * PX * size
	if first:
		_parts["lids"].visible = false

func _dress(part: String, art: String) -> void:
	var sprite: Sprite2D = _parts[part]
	var texture: Texture2D = _art[art]
	if sprite.texture != texture:
		sprite.texture = texture
