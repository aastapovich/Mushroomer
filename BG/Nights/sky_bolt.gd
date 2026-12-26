class_name SkyBolt
extends Node2D
## Молния с неба, вся на шейдере: шум изгибает прямую, вдоль неё тонкая белая жилка и синее свечение облачками.
## По сторонам отходят ветки, каждая начинается точно на стволе. Ноль — место удара в землю. Кого бьёт, решает storm.gd.

const GROW := 0.05             # за столько долетает до земли
const FLASHES := [[0.0, 0.11], [0.17, 0.08]]   # вспышки: начало и длина, секунды; между ними жилка почти гаснет
const FADE := 0.5              # потом остывает: белое уходит в синеву и тает
const WIDE := 640.0            # ширина полотна: ствол гуляет, ветки уходят вбок
const LOOK := "shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec2 size;
uniform float seed;
uniform float grown;            // докуда долетела, 0..1
uniform float hot;              // яркость
uniform float core;             // толщина жилки, точек
uniform float wander;           // насколько гуляет ствол, точек
uniform vec3 tint = vec3(0.3, 0.44, 1.0);
uniform vec3 forks[4];          // где начинается, куда и как круто, какой длины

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
float fbm(vec2 p) {             // шесть слоёв шума: крупный изгиб, потом всё мельче
	float sum = 0.0, power = 0.5;
	for (int i = 0; i < 6; i++) {
		sum += power * noise(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 7.1;
		power *= 0.5;
	}
	return sum * 2.0 - 1.0;
}
void fragment() {
	vec2 at = (UV - vec2(0.5, 1.0)) * size;       // от места удара
	vec2 p = at / 170.0 + seed;
	float hold = smoothstep(0.0, 210.0, -at.y);   // к земле сходится в точку
	float trunk = at.x + fbm(p + TIME * 0.25) * wander * mix(0.04, 1.0, hold);
	float light = core / (abs(trunk) + 0.7);
	for (int i = 0; i < 4; i++) {
		float down = (UV.y - forks[i].x) * size.y;
		float t = down / forks[i].z;
		if (t > 0.0 && t < 1.0) {
			float line = trunk - forks[i].y * down + fbm(p * 1.4 + float(i) * 9.0) * down * 0.55;
			light += core * 0.5 * pow(1.0 - t, 0.8) / (abs(line) + 0.7);
		}
	}
	light *= smoothstep(0.5, 0.3, abs(UV.x - 0.5)) * smoothstep(grown + 0.01, grown - 0.03, UV.y);
	light = max(light - 0.035, 0.0);              // край полотна не виден
	COLOR = vec4(tint * light * hot, 1.0);
}"

static var _shader: Shader
static var _soft: GradientTexture2D

var tall: float = 900.0        # от земли до верха экрана
var thick: float = 4.2
var sway: float = 105.0
var dim: float = 1.0           # дальняя — бледнее
var _age: float = 0.0
var _sheet := ColorRect.new()
var _spot: Sprite2D            # свет у земли

## Ударить в точку at. tall — откуда летит; far — за лесом: тонкая, бледная, без света на земле
static func strike(stage: Node, at: Vector2, height: float, far: bool = false) -> SkyBolt:
	var bolt := SkyBolt.new()
	bolt.tall = height
	bolt.position = at
	if far:
		bolt.thick = 1.5
		bolt.sway = 60.0
		bolt.dim = 0.75
	else:
		bolt.z_index = 14
	stage.add_child(bolt)
	return bolt

func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = LOOK
	var paint := ShaderMaterial.new()
	paint.shader = _shader
	var forks := PackedVector3Array()
	for i in 4:
		var side: float = [-1.0, 1.0][i % 2]
		forks.append(Vector3(randf_range(0.08, 0.72), side * randf_range(0.45, 1.1), tall * randf_range(0.16, 0.34)))
	paint.set_shader_parameter("size", Vector2(WIDE, tall))
	paint.set_shader_parameter("seed", randf() * 80.0)
	paint.set_shader_parameter("core", thick)
	paint.set_shader_parameter("wander", sway)
	paint.set_shader_parameter("forks", forks)
	_sheet.material = paint
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.position = Vector2(-WIDE / 2.0, -tall)
	_sheet.size = Vector2(WIDE, tall)
	add_child(_sheet)
	if z_index > 0:
		_spot = Sprite2D.new()
		_spot.texture = soft()
		_spot.material = CanvasItemMaterial.new()
		_spot.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_spot.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		add_child(_spot)
	_show(0.0)

## Материал с таким шейдером. Код — раньше материала: иначе Godot 4.8 молча рисует белым
static func look(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var paint := ShaderMaterial.new()
	paint.shader = shader
	return paint

## Круглое пятно света с мягким краем, 128 точек
static func soft() -> GradientTexture2D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.gradient = Gradient.new()
		_soft.gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 1.0])
		_soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
		_soft.width = 128
		_soft.height = 128
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	return _soft

func _process(delta: float) -> void:
	_age += delta
	var end: float = FLASHES[-1][0] + FLASHES[-1][1]
	if _age > end + FADE:
		queue_free()
		return
	var hot := 0.22
	for flash in FLASHES:
		if _age >= flash[0] and _age < flash[0] + flash[1]:
			hot = 1.0
	if _age > end:
		hot = pow(1.0 - (_age - end) / FADE, 2.2)
	_show(hot)

func _show(hot: float) -> void:
	var cool := clampf((_age - 0.25) / FADE, 0.0, 1.0)
	_sheet.material.set_shader_parameter("grown", clampf(_age / GROW, 0.02, 1.1))
	_sheet.material.set_shader_parameter("hot", hot * dim)
	_sheet.material.set_shader_parameter("core", thick * lerpf(1.0, 0.45, cool))
	if _spot:
		var landed := _age >= GROW
		_spot.visible = landed
		_spot.scale = Vector2(4.4, 0.9) * lerpf(1.0, 0.7, cool)
		_spot.modulate = Color(0.45, 0.62, 1.0, 0.95 * hot)
