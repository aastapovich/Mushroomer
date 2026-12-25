class_name SwampSide
extends Node
## Лес и болото второго уровня. По одну сторону границы предболотный лес: сухие сосны, сосенки, кусты,
## по другую — болото. Слои встают в тот же BG вместо лиственного леса, маска прячет лес справа и болото слева.
## Дальние слои меняются плавно, ближние — почти сразу, самые дальние — общие.
## Рисунки — tools/forest/swamp_generator.py

const ART := "res://Assets/World/Swamp/%s.png"
const TOP := -247.0            # запас рисунков над кадром, как у леса
const WIDE := 2560             # ширина рисунков, кроме неба
const COMMON := ["01", "02"]
const FOREST := ["03", "05", "06", "08", "09", "10", "11"]
# Слой болота и на скольких точках лес сменяется им
const LAYERS := [["00", 1100.0], ["03", 700.0], ["05", 520.0], ["06", 420.0], ["08", 300.0], ["09", 150.0], ["11", 150.0]]
# Отражения в воде: каждое едет с той же скоростью, что и слой, который отражает, поэтому всегда стоит под своим деревом
const MIRRORS := ["01", "02", "03", "05", "06", "08"]
const WATER_Y := 505.0         # отсюда начинаются рисунки отражений
const WATER_SOFT := 520.0      # как у самой воды
const FOREST_ONLY := [["10", 200.0]]   # в болоте на этом месте ничего нет
const MASK := "shader_type canvas_item;
uniform float edge;
uniform float soft;
uniform float side;
void fragment() { COLOR.a *= smoothstep(-0.5, 0.5, side * (SCREEN_UV.x - edge) / soft); }"

# То же и дрожит, как в воде: чем ближе к нам, тем сильнее
const RIPPLE := "shader_type canvas_item;
uniform float edge;
uniform float soft;
uniform float side;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	float y = UV.y / TEXTURE_PIXEL_SIZE.y;
	float shift = sin(y * 0.55 - TIME * 1.6) * 0.55 + sin(y * 0.23 + TIME * 1.1) * 0.5;
	vec2 at = vec2(fract(UV.x + shift * (0.6 + y * 0.022) * TEXTURE_PIXEL_SIZE.x), UV.y);
	COLOR = tint * texture(TEXTURE, at);
	COLOR.a *= smoothstep(-0.5, 0.5, side * (SCREEN_UV.x - edge) / soft);
}"

var border: float = 0.0        # где по карте кончается лес
var _shader := Shader.new()
var _ripple := Shader.new()
var _masks: Array = []         # [материал, ширина перехода]

static func add(game: Node2D, at: float) -> SwampSide:
	var side := SwampSide.new()
	side.border = at
	side._shader.code = MASK
	side._ripple.code = RIPPLE
	side._build(game.get_node("BG"))
	game.get_node("TileMapLayer").material = side._mask(-1.0, 150.0)
	game.add_child(side)
	return side

func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(_follow)   # после камеры, иначе граница дрожит

func _build(bg: Node) -> void:
	for number in COMMON:
		_redraw(bg, number, "layer_" + number)
	for number in FOREST:
		_redraw(bg, number, "fen_" + number)
	for entry in LAYERS:
		var forest: Parallax2D = bg.get_node("Layer_%d" % int(entry[0]))
		if entry[0] != "00":   # небо леса остаётся под болотным: на нём тёплый рассвет
			forest.get_node("Sprite2D").material = _mask(-1.0, entry[1])
		var swamp := _layer(bg, forest, "Swamp_" + entry[0], "layer_" + entry[0], TOP, _mask(1.0, entry[1]))
		bg.move_child(swamp, forest.get_index() + 1)
	var after: int = bg.get_node("Swamp_05").get_index()
	for number in MIRRORS:
		after += 1
		var like: Parallax2D = bg.get_node("Layer_%d" % int(number))
		bg.move_child(_layer(bg, like, "Mirror_" + number, "mirror_" + number, WATER_Y, _mask(1.0, WATER_SOFT, _ripple)), after)
	for entry in FOREST_ONLY:
		bg.get_node("Layer_%s/Sprite2D" % entry[0]).material = _mask(-1.0, entry[1])

# Рисунок, который едет так же, как слой like
func _layer(bg: Node, like: Parallax2D, title: String, art: String, top: float, material: ShaderMaterial) -> Parallax2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART % art)
	sprite.centered = false
	sprite.position.y = top
	sprite.material = material
	var layer := Parallax2D.new()
	layer.name = title
	layer.z_index = like.z_index
	layer.scroll_scale = like.scroll_scale
	layer.repeat_size = Vector2(sprite.texture.get_width(), 0)
	layer.repeat_times = 3
	layer.follow_viewport = false
	layer.add_child(sprite)
	bg.add_child(layer)
	return layer

# Меняет рисунок лесного слоя
func _redraw(bg: Node, number: String, art: String) -> void:
	var layer: Parallax2D = bg.get_node("Layer_%d" % int(number))
	var picture: Sprite2D = layer.get_node("Sprite2D")
	picture.region_enabled = false
	picture.position.y = TOP
	picture.texture = load(ART % art)
	layer.repeat_size.x = WIDE

func _mask(side: float, soft: float, shader: Shader = _shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("side", side)
	_masks.append([material, soft])
	return material

func _follow() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport()
	var width := view.get_visible_rect().size.x
	var edge: float = (view.get_canvas_transform() * Vector2(border, 0.0)).x / width
	for mask in _masks:
		mask[0].set_shader_parameter("edge", edge)
		mask[0].set_shader_parameter("soft", mask[1] / width)
