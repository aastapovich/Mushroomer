class_name Vignette
extends CanvasLayer
## Виньетка: края кадра темнее середины. Лежит над игрой, но под надписями и меню.
## Внизу слабее, чтобы врага у края экрана было видно.

const SHADER := "shader_type canvas_item;
render_mode unshaded;
uniform float strength;
uniform vec3 tint : source_color = vec3(0.004, 0.02, 0.03);
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.58)) * vec2(1.0, 0.7);   // по высоте слабее: луна остаётся светлой
	float dark = smoothstep(0.24, 0.72, length(p));
	dark *= mix(1.0, 0.6, smoothstep(0.6, 0.95, UV.y));
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);   // без полос на тёмном
	COLOR = vec4(tint, clamp(dark * strength + (grain - 0.5) / 200.0, 0.0, 1.0));
}"

static func add(game: Node, strength: float) -> Vignette:
	var vignette := Vignette.new()
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("strength", strength)
	var cover := ColorRect.new()
	cover.material = material
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.add_child(cover)
	game.add_child(vignette)
	game.move_child(vignette, 0)
	return vignette

func _init() -> void:
	layer = 0
