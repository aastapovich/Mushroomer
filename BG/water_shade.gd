class_name WaterShade
extends Sprite2D
## Размытая тень на воде под тем, кто летит над болотом: Баба-яга или ворона. Чем выше летит, тем она бледнее и дальше от тропы.

const NEAR := 634.0            # где лежит, когда летят у самой земли
const FAR := 604.0             # и когда высоко
const HIGH := 260.0
const FLAT := 0.42             # сплющена: вода лежит, а не стоит
const TINT := Color(0.01, 0.03, 0.04)
const LOOK := "shader_type canvas_item;
varying vec4 tint;
varying float deep;
void vertex() { tint = COLOR; deep = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y; }
void fragment() {
	float shift = sin(deep * 0.5 - TIME * 2.0) * 3.0 + sin(deep * 0.21 + TIME * 1.3) * 3.0;
	vec2 at = UV + vec2(shift, 0.0) * TEXTURE_PIXEL_SIZE;
	float sum = 0.0;
	for (int i = 0; i < 9; i++)
		sum += textureLod(TEXTURE, at + (vec2(float(i % 3), float(i / 3)) - 1.0) * 7.0 * TEXTURE_PIXEL_SIZE, 2.5).a;
	COLOR = vec4(tint.rgb, tint.a * sum / 9.0 * smoothstep(648.0, 640.0, deep));
}"

var who: Node2D
var border: float = 0.0        # левее воды нет
var size: float = 1.0
var flies: Callable            # летит ли сейчас; пешком тени на воде нет
var facing: Callable           # куда смотрит
var _seen: float = 0.0

static func under(target: Node2D, picture: Texture2D, wide: float, water_from: float, is_flying: Callable, side: Callable) -> WaterShade:
	var shade := WaterShade.new()
	shade.who = target
	shade.texture = picture
	shade.size = wide / picture.get_width()
	shade.border = water_from
	shade.flies = is_flying
	shade.facing = side
	target.get_parent().add_child(shade)
	return shade

func _ready() -> void:
	z_index = -5                   # над водой, позади тропы и героя
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = LOOK
	modulate = Color(TINT, 0.0)

func _process(delta: float) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree():
		queue_free()
		return
	var high := clampf((Gib.GROUND - who.global_position.y) / HIGH, 0.0, 1.0)
	position = Vector2(who.global_position.x, lerpf(NEAR, FAR, high))
	scale = Vector2(-facing.call(), -FLAT) * size * lerpf(0.95, 1.1, high)
	_seen = move_toward(_seen, 1.0 if flies.call() else 0.0, delta * 3.0)
	modulate.a = _seen * lerpf(0.75, 0.55, high) * smoothstep(border + 40.0, border + 260.0, position.x)
