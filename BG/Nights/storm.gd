class_name StormNight
extends Node
## Гроза на болоте: дождь, зарницы за лесом и молнии в землю. Перед ударом на траве метка.
## Молния не разбирает своих и чужих: героя ранит, скелета рассыпает — их можно заманить. Саму лавку не трогает.
## mild — просто дождь: сверкает и гремит вдали, никого не бьёт.

const EVERY := Vector2(2.4, 4.4)   # секунд между ударами рядом с героем
const FAR_EVERY := Vector2(5.0, 10.0)  # между зарницами за лесом
const WARN := 1.15             # столько горит метка
const RADIUS := 92.0           # кого достаёт
const SHOP_SAFE := 250.0       # ближе к лавке не бьёт
const VIEW := 620.0            # не дальше от героя: удар всегда на глазах
const AT_HERO := 0.45          # какая доля ударов метит в самого героя
const COLOR := Color(0.5, 0.74, 1.0)
const MOONLIT := ["MoonLayer", "Layer_4", "Layer_7"]   # луна и её лучи: за тучами их нет
const RAIN := "shader_type canvas_item;
render_mode unshaded;
uniform float power;
uniform float flash;
uniform vec2 eye;               // левый верхний угол экрана на карте
uniform vec2 size;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
// Капли одного слоя: в каждом столбце свои, летят чуть наискосок
float sheet(vec2 px, float wide, float gap, float speed, float tail, float thin, float seed) {
	px.x += px.y * 0.13;
	float column = floor(px.x / wide);
	float shift = hash(vec2(column, seed));
	float y = px.y / gap - TIME * speed / gap * (0.85 + 0.3 * shift) + shift * 31.0;
	vec2 drop = vec2(column, floor(y) + seed * 7.0);
	float there = step(hash(drop), 0.62 * power);
	float x = abs(fract(px.x / wide) - 0.15 - 0.7 * hash(drop + 3.7)) * wide;
	float f = fract(y);
	return there * smoothstep(thin, thin * 0.3, x) * smoothstep(1.0 - tail, 1.0, f) * smoothstep(1.0, 0.985, f);
}
void fragment() {
	vec2 px = UV * size;
	float rain = 0.13 * sheet(px + eye * 0.5, 15.0, 210.0, 1150.0, 0.24, 0.8, 1.0)
		+ 0.2 * sheet(px + eye * 0.8, 31.0, 330.0, 1500.0, 0.26, 1.1, 2.0)
		+ 0.26 * sheet(px + eye * 1.15, 74.0, 620.0, 2100.0, 0.22, 1.6, 3.0);
	float cloud = 0.42 * power * smoothstep(0.55, 0.0, UV.y);         // тучи: верх неба темнее
	float light = 0.3 * flash * mix(1.0, 0.35, UV.y);
	float a = clamp(rain * (1.0 + 2.0 * flash) + light + cloud * (1.0 - flash), 0.0, 1.0);
	vec3 color = mix(vec3(0.02, 0.03, 0.05), vec3(0.68, 0.8, 0.97), clamp((rain * 4.0 + light) / max(a, 0.001), 0.0, 1.0));
	COLOR = vec4(color, a);
}"

var game: Node                 # swamp.gd
var on: bool = true            # false — кончается
var power: float = 0.0
var full: float = 1.0          # насколько сильный
var mild: bool = false
var come: float = 14.0         # за сколько секунд расходится
var next_in: float = 3.0       # столько до следующей метки
var hits: int = 0              # скольких скелетов уже рассыпала
var _far_in: float = 3.0
var _flash: float = 0.0
var _marks: Array = []         # [место, сколько осталось]
var _told: bool = false
var _time: float = 0.0
var _sheet := ColorRect.new()
var _glare := DirectionalLight2D.new()   # от вспышки светлеет всё вокруг
var _back := Parallax2D.new()  # зарницы: за деревьями
var _splash := Node2D.new()
var _glow := Node2D.new()      # метки на траве

func _ready() -> void:
	var over := CanvasLayer.new()
	over.layer = 0
	add_child(over)
	_sheet.material = SkyBolt.look(RAIN)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(_sheet)
	_glare.color = Color(0.62, 0.76, 1.0)
	_glare.energy = 0.0
	_glare.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(_glare)
	var bg: Node = game.get_node("BG")
	_back.scroll_scale = Vector2.ZERO
	_back.follow_viewport = false
	_back.repeat_size = Vector2(5000, 0)
	_back.z_index = bg.get_node("Layer_0").z_index
	bg.add_child(_back)
	bg.move_child(_back, bg.get_node("CloudsNear").get_index() + 1)
	bg.fit()
	_splash.z_index = 11
	_splash.draw.connect(_draw_splashes)
	add_child(_splash)
	_glow.z_index = 13
	_glow.material = CanvasItemMaterial.new()
	_glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.draw.connect(_draw_marks)
	add_child(_glow)

func _process(delta: float) -> void:
	_time += delta
	power = move_toward(power, full if on else 0.0, delta / (come if on else 8.0))
	if not on and power == 0.0:
		_back.queue_free()
		_moonlight(1.0)
		queue_free()
		return
	_flash = maxf(_flash - delta * (4.5 if _flash > 0.6 else 1.4), 0.0)
	_glare.energy = _flash * 0.75 * Juice.strength()
	_moonlight(lerpf(1.0, 0.1, power))
	var to_map: Transform2D = _sheet.get_viewport().get_canvas_transform().affine_inverse()
	_sheet.material.set_shader_parameter("power", power)
	_sheet.material.set_shader_parameter("flash", _flash * Juice.strength())
	_sheet.material.set_shader_parameter("eye", to_map.origin)
	_sheet.material.set_shader_parameter("size", _sheet.size)
	_splash.queue_redraw()
	_glow.queue_redraw()
	if game.cutscene:
		return
	_far_in -= delta
	if _far_in <= 0.0 and power > 0.3:
		_far_in = randf_range(FAR_EVERY.x, FAR_EVERY.y)
		far_flash()
	if mild:
		return
	for mark in _marks.duplicate():
		mark[1] -= delta
		if mark[1] <= 0.0:
			_marks.erase(mark)
			hit(mark[0])
	if power < 0.8 or not on or not game.player.alive:
		return
	next_in -= delta
	if next_in <= 0.0:
		next_in = randf_range(EVERY.x, EVERY.y)
		aim(_target())

func _moonlight(share: float) -> void:
	for layer in MOONLIT:
		game.get_node("BG/" + layer).modulate.a = share

## Половина молний метит в героя, остальные — куда придётся вокруг него
func _target() -> float:
	var hero: Node2D = game.player
	var x: float = hero.global_position.x
	if randf() < AT_HERO:
		x += hero.velocity.x * 0.4
	else:
		x += randf_range(150.0, VIEW) * [-1.0, 1.0].pick_random()
	var gap: float = x - Signals.shop.global_position.x
	if absf(gap) < SHOP_SAFE:
		x = Signals.shop.global_position.x + (SHOP_SAFE + randf() * 120.0) * (1.0 if gap >= 0.0 else -1.0)
	return x

## Метка на траве: сюда сейчас ударит
func aim(x: float) -> void:
	if not _told:
		_told = true
		game.get_node("UI/HUD").hint("Светится трава — сейчас ударит молния", 3.0)
	_marks.append([x, WARN])
	var at := Vector2(x, Gib.GROUND - 3.0)
	Juice.spray(at, Spray.SOULS, 7, Vector2.UP, COLOR)   # искры тянутся от земли к туче

func hit(x: float) -> void:
	var at := Vector2(x, Gib.GROUND - 1.0)
	var top: float = _sheet.get_viewport().get_canvas_transform().affine_inverse().origin.y
	SkyBolt.strike(game.player.get_parent(), at, at.y - top + 40.0)
	Sounds.play("Гром_%d" % randi_range(1, 2), at, 0.06)
	_flash = 1.0
	Juice.shake_at(at, 0.6)
	Juice.ground(GroundFx.CRACK, at, RADIUS * 0.9, COLOR, 0.9)
	Juice.spray(at, Spray.STONES, 9, Vector2.UP)
	Juice.spray(at, Spray.SPARKS, 12, Vector2.UP, COLOR)
	Juice.spray(at, Spray.DUST, 6, Vector2.UP)
	_strike_all(x)

func _strike_all(x: float) -> void:
	var tree := get_tree()
	for enemy in tree.get_nodes_in_group("skeletons") + tree.get_nodes_in_group("mushrooms") + tree.get_nodes_in_group("bosses") \
			+ tree.get_nodes_in_group("spiders") + tree.get_nodes_in_group("kikimoras"):
		if absf(enemy.global_position.x - x) > RADIUS or not enemy.visible or ("alive" in enemy and not enemy.alive):
			continue
		if enemy.is_in_group("bosses"):
			enemy.take_magic(Balance.STORM_BOSS)
		elif enemy.is_in_group("skeletons"):
			hits += 1
			enemy.take_damage(enemy.health)
		elif enemy.is_in_group("mushrooms"):
			var life: Node = enemy.get_node("Mob_health")
			if life.health > 0:
				enemy.take_damage(maxi(roundi(life.health_bar.max_value * 0.4), 1))
		else:
			enemy.take_damage(1)
	var hero = game.player
	if hero.alive and absf(hero.global_position.x - x) < RADIUS - 12.0:
		hero.take_damage(Balance.STORM_HERO, x, 420.0, 260.0, true)

## Зарница: молния где-то за лесом, гром доходит позже
func far_flash() -> void:
	var wide := _sheet.size.x
	var bolt := SkyBolt.strike(_back, Vector2(randf_range(0.08, 0.92) * wide, 470.0), 470.0 + Global.extra_view().y, true)
	bolt.modulate = Color(1, 1, 1, 0.9)
	_flash = maxf(_flash, 0.4)
	await get_tree().create_timer(randf_range(0.4, 1.3), false).timeout
	if is_inside_tree():
		Sounds.play("Гром_дальний_%d" % randi_range(1, 2), game.player.global_position + Vector2(randf_range(-500, 500), -200), 0.08)

# Трава светится, свет сходится к середине, над ним дрожат тонкие разряды. Чем ближе удар, тем ярче
func _draw_marks() -> void:
	var spot := SkyBolt.soft()
	for mark in _marks:
		var t: float = 1.0 - clampf(mark[1] / WARN, 0.0, 1.0)
		var at := Vector2(mark[0], Gib.GROUND + 1.0)
		var beat := 0.75 + 0.25 * sin(_time * lerpf(14.0, 46.0, t))
		for layer in [[1.5, 26.0, 0.5], [0.85, 11.0, 0.6]]:
			var half := Vector2(RADIUS * layer[0], layer[1])
			_glow.draw_texture_rect(spot, Rect2(at - half, half * 2.0), false, Color(COLOR, layer[2] * lerpf(0.55, 1.5, t) * beat))
		for side: float in [-1.0, 1.0]:        # края сходятся к месту удара
			var x := side * RADIUS * lerpf(1.0, 0.12, t)
			_glow.draw_texture_rect(spot, Rect2(at + Vector2(x - 7.0, -30.0), Vector2(14.0, 40.0)), false, Color(COLOR.lightened(0.3), 0.9 * beat))
		for i in 7:
			var foot := at + Vector2((i / 3.0 - 1.0) * RADIUS * lerpf(0.9, 0.25, t), 0.0)
			var line := PackedVector2Array([foot])
			for step in 4:
				line.append(line[-1] + Vector2(randf_range(-6.0, 6.0), -randf_range(4.0, 7.0 + 14.0 * t)))
			_glow.draw_polyline(line, Color(0.78, 0.9, 1.0, (0.25 + 0.6 * t) * randf_range(0.3, 1.0)), 1.6, true)

# Капли бьются о землю: кружок расходится, от него две брызги
func _draw_splashes() -> void:
	var to_map: Transform2D = _sheet.get_viewport().get_canvas_transform().affine_inverse()
	var wide := _sheet.size.x + 80.0
	for i in 46:
		var clock := _time * 2.4 + i * 0.381
		var turn := floorf(clock)
		var t := clock - turn
		if t > 0.75:
			continue
		t /= 0.75
		var spot := fmod(absf(sin(turn * 12.9 + i * 78.2)) * 43758.5, 1.0)
		var at := Vector2(floorf(to_map.origin.x / wide) * wide + spot * wide, Gib.GROUND + 2.0 + 52.0 * fmod(spot * 17.0, 1.0))
		if at.x < to_map.origin.x - 40.0:
			at.x += wide
		var pale := Color(0.72, 0.84, 1.0, 0.34 * power * (1.0 - t) * (1.0 + _flash))
		_splash.draw_set_transform(at, 0.0, Vector2(1.0, 0.3))
		_splash.draw_arc(Vector2.ZERO, 2.0 + 9.0 * t, 0.0, TAU, 14, pale, 1.4)
		_splash.draw_set_transform(at)
		for side: float in [-1.0, 1.0]:
			_splash.draw_circle(Vector2(side * 9.0 * t, -26.0 * t * (1.0 - t) * 1.6), 1.1, pale)
	_splash.draw_set_transform(Vector2.ZERO)
