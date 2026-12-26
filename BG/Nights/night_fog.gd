class_name NightFog
extends Node2D
## Туман с болота: лежит в низине. Три окна, каждое своей высоты, чтобы видеокарта не красила лишнего.
## Нижнее — молоко от земли до плеч, вокруг героя расступается; среднее — клубы выше голов: враг то виден, то нет;
## верхнее — жидкие облачка между деревьями, позади всех. Из-под боя с боссом туман уходит.

const LOW := 150.0             # высота нижнего окна над землёй: молоко по подбородок и запас на волны
const MID := Vector2(22.0, 180.0)      # среднее: от и до
const HIGH := Vector2(40.0, 400.0)     # верхнее
const LAMPS := Vector2(150.0, 620.0)   # у фонарей лавки туман ниже и теплее
const STEP := 88.0             # на столько молоко расступается вокруг героя
const COMMON := "shader_type canvas_item;
render_mode unshaded;
uniform float power;
uniform float dawn;             // утренний: светлее и теплее
uniform vec2 eye;               // левый верхний угол окна на карте
uniform vec2 size;
uniform float ground;
uniform float border;
uniform float camera;
uniform vec2 shop;
uniform vec2 hero;
uniform vec2 lamps;
uniform float step_wide;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 5.3) * 0.28 + noise(p * 4.3 + 1.7) * 0.15 + noise(p * 8.7) * 0.07;
}
vec3 morning(vec3 color) { return mix(color, color * vec3(1.42, 1.3, 1.16) + vec3(0.05, 0.03, 0.01), dawn); }
float by_lamp(float x) { return 1.0 - smoothstep(lamps.x, lamps.y, abs(x - shop.x)); }
float by_hero(float x) { return exp(-pow((x - hero.x) / step_wide, 2.0)) * smoothstep(170.0, 60.0, ground - hero.y); }
"
const MILK := COMMON + "void fragment() {
	vec2 at = eye + UV * size;
	float h = ground - at.y;
	float wave = fbm(vec2(at.x * 0.0052 - TIME * 0.035, 7.0 + TIME * 0.04));
	float slow = fbm(at * vec2(0.0055, 0.015) + vec2(TIME * 0.05, TIME * 0.015));
	float puff = mix(slow, fbm(at * vec2(0.011, 0.026) + vec2(-TIME * 0.08, 3.0) + slow * 1.5), 0.5);
	float lamp = by_lamp(at.x), aside = by_hero(at.x);
	float top = (84.0 + (wave - 0.45) * 52.0 + 6.0 * smoothstep(border - 200.0, border + 200.0, at.x)) * (1.0 - 0.5 * lamp) * (1.0 - 0.85 * aside);
	float edge = h + (puff - 0.5) * 48.0 * (1.0 - 0.5 * aside);
	float a = (1.0 - smoothstep(top * 0.72, top + 14.0, edge)) * mix(0.98, 0.45, max(aside, lamp * 0.35));
	a *= smoothstep(0.0, 14.0, size.y * UV.y);
	vec3 color = mix(vec3(0.2, 0.3, 0.33), vec3(0.53, 0.65, 0.66), smoothstep(0.28, 0.7, puff) * mix(0.55, 1.0, smoothstep(-60.0, top, h)));
	color += vec3(0.34, 0.19, 0.02) * lamp * smoothstep(0.25, 0.7, puff);
	COLOR = vec4(morning(color), power * a);
}"
const PUFFS := COMMON + "void fragment() {
	vec2 at = eye + UV * size;
	float h = ground - at.y;
	float slow = fbm(at * vec2(0.0062, 0.011) + vec2(-TIME * 0.075, TIME * 0.01));
	float puff = mix(slow, fbm(at * vec2(0.013, 0.027) + vec2(-TIME * 0.12, 9.0) + slow * 1.7), 0.42);
	float lamp = by_lamp(at.x);
	float clot = smoothstep(0.46, 0.6, puff);                  // клуб; между ними просвет
	float a = mix(0.5, 0.95, clot);
	a = mix(a, min(mix(0.12, 0.94, clot), 0.42), by_hero(at.x));                   // самого героя насовсем не прячем
	a *= (1.0 - smoothstep(108.0, 158.0, h - (slow - 0.5) * 90.0)) * smoothstep(1.0, 0.72, UV.y) * smoothstep(0.0, 0.12, UV.y) * (1.0 - 0.5 * lamp);
	vec3 color = mix(vec3(0.21, 0.31, 0.34), vec3(0.47, 0.59, 0.6), smoothstep(0.36, 0.7, puff) * mix(0.75, 1.0, smoothstep(20.0, 120.0, h)));
	color += vec3(0.3, 0.17, 0.02) * lamp * clot;
	COLOR = vec4(morning(color), power * a);
}"
const CLOUDS := COMMON + "void fragment() {
	vec2 at = eye + UV * size;
	float h = ground - at.y;
	vec2 far = vec2(at.x - camera * 0.35, at.y);               // дальше — значит едет медленнее
	float slow = fbm(far * vec2(0.0045, 0.0135) + vec2(-TIME * 0.03, TIME * 0.006));
	float puff = mix(slow, fbm(far * vec2(0.009, 0.026) + vec2(TIME * 0.03, 4.0) + slow * 1.5), 0.4);
	float low = smoothstep(border - 300.0, border + 300.0, at.x);
	float over = 1.0 - smoothstep(70.0, mix(150.0, 200.0, low), h + (slow - 0.5) * 120.0);     // над самой водой гуще
	float a = max(0.36 * smoothstep(0.46, 0.68, puff), over * mix(0.4, 0.75, smoothstep(0.3, 0.65, puff)));
	a *= smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.85, UV.y) * (1.0 - 0.3 * by_lamp(at.x));
	vec3 color = mix(vec3(0.18, 0.28, 0.31), vec3(0.43, 0.56, 0.58), smoothstep(0.3, 0.7, puff));
	color += vec3(0.3, 0.17, 0.02) * by_lamp(at.x) * smoothstep(0.25, 0.7, puff);
	COLOR = vec4(morning(color), power * a);
}"

var game: Node                 # swamp.gd
var on: bool = true
var power: float = 0.0
var come: float = 14.0
var goes: float = 7.0          # за сколько секунд рассеется
var full: float = 1.0          # насколько густой
var dawn: float = 0.0          # 1 — утренний, просто для красоты
var _milk := ColorRect.new()
var _puffs := ColorRect.new()
var _clouds := ColorRect.new()
var _eyes := Node2D.new()      # под клубами: они их и закрывают
var _embers := Node2D.new()    # чуть тлеют сквозь любой клуб, чтобы удар не прилетел ниоткуда

func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for pair in [[_clouds, CLOUDS], [_milk, MILK], [_eyes, ""], [_puffs, PUFFS], [_embers, ""]]:
		var part: CanvasItem = pair[0]
		part.z_index = -4 if part == _clouds else 13   # облачка — над водой, позади тропы и всех, кто на ней
		add_child(part)
		if part is Node2D:
			part.material = glow
			part.draw.connect(_draw_eyes.bind(part, 1.0 if part == _eyes else 0.3))
			continue
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.material = SkyBolt.look(pair[1])
		for value in [["lamps", LAMPS], ["step_wide", STEP], ["ground", Gib.GROUND], ["border", game.border], ["dawn", dawn]]:
			part.material.set_shader_parameter(value[0], value[1])
	RenderingServer.frame_pre_draw.connect(_follow)   # после камеры, иначе туман дрожит

func _process(delta: float) -> void:
	var wanted := full if on and not game.boss_fight() else 0.0
	power = move_toward(power, wanted, delta / (come if wanted > 0.0 else 7.0 if on else goes))
	if not on and power == 0.0:
		queue_free()
		return
	_eyes.queue_redraw()
	_embers.queue_redraw()

func _follow() -> void:
	if not is_inside_tree():
		return
	var to_map := get_viewport().get_canvas_transform().affine_inverse()
	var view := Rect2(to_map.origin, get_viewport().get_visible_rect().size * to_map.get_scale())
	_window(_milk, view, Gib.GROUND - LOW, view.end.y)
	_window(_puffs, view, Gib.GROUND - MID.y, Gib.GROUND - MID.x)
	_window(_clouds, view, Gib.GROUND - HIGH.y, Gib.GROUND - HIGH.x)

func _window(part: ColorRect, view: Rect2, from: float, to: float) -> void:
	part.global_position = Vector2(view.position.x, from)
	part.size = Vector2(view.size.x, to - from)
	for pair in [["power", smoothstep(0.0, 1.0, power)], ["eye", part.global_position], ["size", part.size], ["camera", view.position.x],
			["shop", Signals.shop.global_position], ["hero", game.player.global_position]]:
		part.material.set_shader_parameter(pair[0], pair[1])

## Насколько туман скрывает это место, 0..1
func hides(at: Vector2) -> float:
	return power * (1.0 - 0.7 * (1.0 - smoothstep(LAMPS.x, LAMPS.y, absf(at.x - Signals.shop.global_position.x))))

# Глаза скелетов горят сквозь туман; изредка моргают
func _draw_eyes(on_what: Node2D, share: float) -> void:
	var spot := SkyBolt.soft()
	var now := Time.get_ticks_msec() / 1000.0
	for mob in get_tree().get_nodes_in_group("skeletons"):
		if not mob.alive or not mob.visible or fmod(now + mob.get_instance_id() % 97 * 0.31, 4.7) < 0.14:
			continue
		var seen := hides(mob.global_position) * share
		if seen < 0.02:
			continue
		for lamp: Node2D in [mob.get_node("Light/PointLight2D2"), mob.get_node("Light/PointLight2D3")]:
			var at := on_what.to_local(lamp.global_position)
			on_what.draw_texture_rect(spot, Rect2(at - Vector2(17, 17), Vector2(34, 34)), false, Color(1.0, 0.12, 0.06, 0.6 * seen))
			on_what.draw_texture_rect(spot, Rect2(at - Vector2(5, 5), Vector2(10, 10)), false, Color(1.0, 0.5, 0.35, seen))
