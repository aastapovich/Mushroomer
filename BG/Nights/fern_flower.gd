class_name FernFlower
extends Node2D
## Папоротник в глухом лесу. Перед закатом на нём раскрывается огненный цветок и горит недолго; его сторожат мёртвые.
## Время считается от расстояния: побежал сразу — клад собран как раз, когда на краю леса появляется ночная волна.
## Успеешь дойти и постоять рядом — из-под земли выйдет горшок с кладом. Не успеешь — погаснет до другой ночи.
## Пока героя нет рядом, видно только зарево у края экрана. Рисунки — tools/fern/fern_generator.py

enum {BUD, OPEN, PICKED, GONE}

const ART := "res://Assets/Fern/%s.png"
const SCALE := 0.5             # рисунки вдвое крупнее, чем в игре
const FROM := -3350.0          # где может вырасти
const TO := -1850.0
const OPENS_AT := 24.0         # ночь позвали раньше срока — раскроется через столько секунд
const ERRAND := 7.0            # отбиться от сторожей, сорвать и собрать клад
const SHY := 20.0              # столько ещё после цветка грибы не выглядывают: успеть вернуться
const FAR := 4200.0            # дальше ждать героя не станет
const CUP := Vector2(0, -78.0) # где сходятся лепестки
const NEAR := 52.0             # отсюда можно сорвать
const PICK_TIME := 0.9         # сколько постоять: удар сбивает
const WAKE := 380.0            # ближе — сторожа встают
const GUARDS := 4
const FIRE := Color(1.0, 0.56, 0.2)
const EYES := [Vector2(-300, -46), Vector2(-190, -62), Vector2(170, -40), Vector2(255, -66), Vector2(360, -48)]
const SWAY := "shader_type canvas_item;
render_mode %s;
uniform float phase = 0.0;
void fragment() {
	float up = 1.0 - UV.y;                                     // чем выше, тем сильнее качает
	float side = abs(UV.x - 0.5) * 2.0;
	vec2 at = UV;
	at.x += (sin(TIME * 1.1 + phase) + 0.4 * sin(TIME * 2.7 + phase)) * 0.009 * up;
	at.y += sin(TIME * 1.5 + UV.x * 5.0 + phase) * 0.012 * side;
	COLOR = texture(TEXTURE, at) * COLOR;
}"

var game: Node                 # swamp.gd
var state: int = BUD
var on: bool = true
var come: float = 14.0         # чтобы было как у других ночей; здесь не нужно
var opens_in: float = OPENS_AT
var red: int = Balance.FERN_RED  # красных алмазов в кладе
var left: float = 0.0          # столько ещё гореть
var heat: float = 0.0          # 0 — холодный куст, 1 — цветок в полную силу
var _pick: float = 0.0
var _shy: float = 0.0
var _awake: bool = false
var _told: bool = false
var _time: float = 0.0
var _lit: Array[Sprite2D] = []
var _petals: Array[Sprite2D] = []
var _bud: Sprite2D
var _flower := Node2D.new()
var _glow := Node2D.new()
var _lamp := PointLight2D.new()
var _far := CanvasLayer.new()  # зарево у края экрана
var _far_spot := TextureRect.new()

func _ready() -> void:
	position = Vector2(_place(), Gib.GROUND)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_glow.material = _unlit(CanvasItemMaterial.BLEND_MODE_ADD)
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_add_bush("back", 0.0)
	_flower.position = CUP
	_flower.material = _unlit(CanvasItemMaterial.BLEND_MODE_MIX)
	add_child(_flower)
	for i in [1, 2, 3]:
		var ring := _sprite("petals_%d" % i, Vector2(100, 107))
		ring.use_parent_material = true
		ring.scale = Vector2.ZERO
		_flower.add_child(ring)
		_petals.append(ring)
	_bud = _sprite("bud", Vector2(47, 64))
	_flower.add_child(_bud)
	_add_bush("front", 1.7)
	_lamp.texture = SkyBolt.soft()
	_lamp.texture_scale = 7.0
	_lamp.color = FIRE
	_lamp.position = CUP
	_lamp.energy = 0.0
	add_child(_lamp)
	_far.layer = 0
	_far_spot.texture = SkyBolt.soft()
	_far_spot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_far_spot.material = _unlit(CanvasItemMaterial.BLEND_MODE_ADD)
	_far_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_far_spot.modulate.a = 0.0
	_far.add_child(_far_spot)
	add_child(_far)

# Глухое место: подальше от кустов и валунов переднего плана, чтобы цветок ничем не закрыло
func _place() -> float:
	var props: Array = game.get_node("Decor/Спереди").get_children().map(func(prop): return prop.global_position.x)
	var best := []
	var x := FROM
	while x <= TO:
		var gap: float = props.reduce(func(least, prop): return minf(least, absf(prop - x)), 1000.0)
		best.append([gap, x])
		x += 50.0
	best.sort_custom(func(a, b): return a[0] > b[0])
	return best[randi() % 6][1]

func _sprite(art: String, zero: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART % art)
	sprite.centered = false
	sprite.offset = -zero
	sprite.scale = Vector2.ONE * SCALE
	return sprite

func _add_bush(art: String, phase: float) -> void:
	for lit in [false, true]:
		var bush := _sprite(art + ("_lit" if lit else ""), Vector2(293, 267))
		bush.material = SkyBolt.look(SWAY % ("unshaded" if lit else "blend_mix"))
		bush.material.set_shader_parameter("phase", phase)
		if lit:
			bush.modulate.a = 0.0
			_lit.append(bush)
		add_child(bush)

func _unlit(blend: CanvasItemMaterial.BlendMode) -> CanvasItemMaterial:
	var plain := CanvasItemMaterial.new()
	plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	plain.blend_mode = blend
	return plain

func _process(delta: float) -> void:
	_time += delta
	var flicker := 1.0 + 0.05 * sin(_time * 9.0) + 0.04 * sin(_time * 23.0)
	for i in 3:                    # лепестки — языки пламени: каждый слой дышит по-своему
		_petals[i].rotation = sin(_time * (1.3 + i * 0.7) + i) * 0.045
		_petals[i].skew = sin(_time * (2.1 + i) + i * 2.0) * 0.05
	for bush in _lit:
		bush.modulate.a = heat * 0.9 * flicker
	_lamp.energy = heat * 1.15 * flicker
	_lamp.enabled = heat > 0.01
	_glow.queue_redraw()
	_show_far(flicker)
	if _shy > 0.0 and state != OPEN:
		_shy -= delta
		if _shy <= 0.0 or not on:
			_shy = 0.0
			get_tree().call_group("mushrooms", "come_back")
	if not on:
		modulate.a = move_toward(modulate.a, 0.0, delta / 4.0)
		if state == OPEN:
			wilt()
		if modulate.a == 0.0:
			queue_free()
		return
	if game.cutscene:
		return
	if state == BUD:
		if game.deep_night():
			opens_in -= delta
		if opens_in <= 0.0 or game.siege_in() <= _run_time() + ERRAND:
			bloom()
	elif state == OPEN:
		left -= delta
		_watch_hero(delta)
		if state == OPEN and left <= 0.0:
			wilt()

# Сколько бежать к цветку от лавки, а если герой дальше — от него
func _run_time() -> float:
	var hero = game.player
	var way := maxf(absf(position.x - Signals.shop.global_position.x), absf(position.x - hero.global_position.x))
	return minf(way, FAR) / (hero.speed * 2.0 * hero.pace)

func bloom() -> void:
	state = OPEN
	left = _run_time() + ERRAND + Balance.FERN_SPARE
	_shy = SHY
	for mushroom in get_tree().get_nodes_in_group("mushrooms"):
		if mushroom.home_origin > position.x and mushroom.home_origin < Signals.shop.global_position.x:
			mushroom.hide_away()   # боятся огненного света
	Sounds.ui("Папоротник_расцвёл")
	game._show_siege_text("В глухом лесу\nчто-то вспыхнуло")
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "heat", 1.0, 1.6)
	tween.tween_property(_bud, "scale", Vector2.ZERO, 0.4)
	for i in 3:
		tween.tween_property(_petals[i], "scale", Vector2.ONE * SCALE, 0.9).set_delay(0.15 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _watch_hero(delta: float) -> void:
	var hero = game.player
	var gap := absf(hero.global_position.x - global_position.x)
	if not _awake and gap < WAKE:
		_awake = true
		_wake_guards()
	if gap < NEAR * 3.0 and not _told:
		_told = true
		game.get_node("UI/HUD").hint("Постой у цветка, чтобы сорвать его", 2.5)
	if gap < NEAR and hero.alive and hero.is_on_floor() and hero.state != hero.DAMAGE and hero.dazed_left <= 0.0:
		_pick += delta
		if _pick >= PICK_TIME:
			_picked()
	else:
		_pick = maxf(_pick - delta * 2.0, 0.0)

# Встают из-под земли по обе стороны и идут на героя
func _wake_guards() -> void:
	for i in GUARDS:
		var guard = game.skeleton_scene.instantiate()
		guard.hunter = true
		guard.speed = 85
		guard.rise_time = 0.8 + i * 0.3
		guard.position = Vector2(position.x + [-95.0, 105.0, -190.0, 200.0][i], game.floor_y)
		game.get_node("Mobs").add_child(guard)
		guard.get_node("Light").modulate.a = game._lights_alpha
		Global.sceleton_count += 1

func _picked() -> void:
	state = PICKED
	_pick = 0.0
	var hero = game.player
	hero.rig.face.triumph()
	Sounds.play("Клад", global_position, 0.0)
	Juice.shake(0.35)
	Flare.add(hero.get_parent(), global_position + CUP, Flare.RING, 130.0, FIRE)
	Juice.spray(global_position + CUP, Spray.EMBERS, 22, Vector2.UP)
	var tween := create_tween()          # цветок взлетает искрой и рассыпается
	tween.tween_property(_flower, "position", CUP + Vector2(0, -70), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_flower, "scale", Vector2.ZERO, 0.25)
	tween.parallel().tween_property(self, "heat", 0.35, 0.8)
	tween.tween_property(self, "heat", 0.0, 5.0)
	_treasure()

# Горшок вылезает из-под земли, фонтаном сыплет монеты и уходит обратно
func _treasure() -> void:
	var pot := _sprite("pot", Vector2(87, 0))
	var size := pot.texture.get_size()
	var side := 1.0 if game.player.global_position.x <= global_position.x else -1.0
	pot.region_enabled = true
	pot.position.x = 92.0 * side
	add_child(pot)
	var rise := func(k: float):      # виден только верх, что уже над землёй
		pot.region_rect = Rect2(0, 0, size.x, maxf(size.y * k, 1.0))
		pot.position.y = 4.0 - size.y * k * SCALE
	rise.call(0.0)
	var at := global_position + Vector2(pot.position.x, -4.0)
	Juice.ground(GroundFx.PILLAR, at, 230.0, FIRE, 1.4)
	Juice.spray(at, Spray.STONES, 10, Vector2.UP)
	var tween := create_tween()
	tween.tween_method(rise, 0.0, 1.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var mobs: Node = game.get_node("Mobs")
	var mouth := at + Vector2(0, -62.0)
	var bursts := 6
	for i in bursts:
		tween.tween_callback(func():
			var share: int = Balance.FERN_GOLD / bursts + (1 if i < Balance.FERN_GOLD % bursts else 0)
			Gold.heap(mobs, mouth, share, 6, 220.0, 520.0)
			Juice.glint(mouth, 26.0, FIRE)
			if i % 2 == 1:
				Diamond.spawn(mobs, mouth, red / 3 + (1 if i / 2 < red % 3 else 0), 240.0, 460.0, true))
		tween.tween_interval(0.22)
	tween.tween_interval(1.5)
	tween.tween_method(rise, 1.0, 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.tween_callback(pot.queue_free)

func wilt() -> void:
	state = GONE
	Sounds.play("Папоротник_погас", global_position, 0.0)
	if on:
		game.get_node("UI/HUD").hint("Зарево погасло", 2.5)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "heat", 0.0, 1.8)
	tween.tween_property(_flower, "modulate", Color(0.3, 0.2, 0.2, 0.0), 1.8)
	tween.tween_property(_flower, "scale", Vector2(0.7, 0.5), 1.8)

# ─── Свет ────────────────────────────────────────────────────────────────────

func _spot(at: Vector2, half: Vector2, color: Color, alpha: float) -> void:
	_glow.draw_texture_rect(SkyBolt.soft(), Rect2(at - half, half * 2.0), false, Color(color, alpha))

func _draw_glow() -> void:
	if state in [BUD, OPEN] and not _awake and game._lights_alpha > 0.5:
		for i in EYES.size():        # мёртвые смотрят из чащи, пока не встанут
			if fmod(_time + i * 1.9, 5.3) < 0.15:
				continue
			for side: float in [-5.0, 5.0]:
				var at: Vector2 = EYES[i] + Vector2(side, 0)
				_spot(at, Vector2(13, 13), Color(1.0, 0.16, 0.08), 0.6)
				_glow.draw_circle(at, 2.0, Color(1.0, 0.4, 0.25))
	if heat <= 0.0:
		return
	var beat := heat * (1.0 + 0.06 * sin(_time * 7.0) + 0.04 * sin(_time * 17.0))
	_spot(CUP, Vector2(430, 300), Color(1.0, 0.45, 0.12), 0.34 * beat)
	_spot(CUP, Vector2(180, 155), Color(1.0, 0.66, 0.25), 0.42 * beat)
	_spot(CUP + Vector2(0, -8), Vector2(74, 74), Color(1.0, 0.76, 0.35), 0.75 * beat)
	_spot(Vector2(0, 8), Vector2(290, 28), Color(1.0, 0.6, 0.25), 0.55 * beat)
	for i in 30:                     # искры поднимаются
		var t := fmod(_time * (0.16 + 0.05 * (i % 4)) + i * 0.137, 1.0)
		var sway := sin(_time * 1.6 + i * 2.4) * (6.0 + 34.0 * t) + (i % 7 - 3) * (4.0 + 13.0 * t)
		var at := CUP + Vector2(sway, -6.0 - 215.0 * t)
		var alpha := heat * sin(minf(t * 6.0, 1.0) * PI / 2.0) * (1.0 - t)
		_spot(at, Vector2.ONE * (8.0 - 4.0 * t), FIRE, 0.75 * alpha)
		_glow.draw_circle(at, 1.6 - 0.8 * t, Color(1.0, 0.92, 0.65, alpha))
	if _pick > 0.0:                  # сколько ещё стоять
		_glow.draw_arc(CUP + Vector2(0, -14), 46.0, -PI / 2.0, -PI / 2.0 + TAU * _pick / PICK_TIME, 40, Color(1.0, 0.9, 0.55, 0.9), 4.0, true)

# Цветок за краем экрана: там дрожит зарево, тем ярче, чем он ближе
func _show_far(flicker: float) -> void:
	var wide := _far_spot.get_viewport_rect().size
	var x := get_global_transform_with_canvas().origin.x
	var off := maxf(-x, x - wide.x)
	var close := clampf(1.0 - off / 3600.0, 0.0, 1.0)
	_far_spot.size = Vector2(620.0, 760.0) * lerpf(0.8, 1.15, close)
	_far_spot.position = Vector2((0.0 if x < 0.0 else wide.x) - _far_spot.size.x / 2.0, wide.y - 300.0 - _far_spot.size.y / 2.0)
	_far_spot.modulate = Color(1.0, 0.45, 0.14, heat * flicker * smoothstep(-60.0, 260.0, off) * lerpf(0.42, 0.85, close) if state == OPEN else 0.0)
