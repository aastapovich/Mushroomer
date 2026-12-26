class_name WowShot
extends Node2D
## Крупный план в уходе лавки: лицо Лукьяна, а в глазах отражается лавка — встаёт на курьи ножки. Ого!
## Лицо то же, что в избе (izba_face.gd), только рисунок крупнее. Картинки — tools/story/leave_close.py parts.
## Точки — от переносицы, как у лица.

const ART := "res://Assets/Story/Wow/"
const DETAIL := 4.0            # точек картинки на точку рисунка
const SPOTS := {"body": Vector2(-170, 84), "head": Vector2(-100, -125), "hair": Vector2(-93, -154), "wrinkles": Vector2(-39, -80), "frown": Vector2(-3, -44), "blush": Vector2(-76, 3),
	"beard": Vector2(-90, 0), "nose": Vector2(-27, -25), "hat": Vector2(-139, -225), "brow_0": Vector2(-68, -51), "whisk_0": Vector2(-70, 24), "cheek_0": Vector2(-84, 10),
	"brow_1": Vector2(16, -51), "whisk_1": Vector2(-1, 24), "cheek_1": Vector2(32, 10)}
const AT := Vector2(622, 322)  # где переносица в кадре 1280×720
const ZOOM := Vector2(2.7, 2.95)       # медленный наезд: от и до
const MIRROR := 320            # сторона отражения в точках
const HUT := 0.52              # во сколько раз в нём мельче лавка
const HUT_AT := Vector2(160, 285)
const AHEAD := Vector2(1.5, -1.5)      # куда глядит сначала и когда лавка встала
const UP := Vector2(1.5, -4.0)
const SPARKS := 26

var level: int = 0             # до чего игрок перестроил лавку

var _face := IzbaFace.new()
var _man := Node2D.new()
var _back := Sprite2D.new()
var _hat := Node2D.new()
var _legs: ChickenLegs
var _shade := TextureRect.new()
var _warm := Sprite2D.new()
var _edge := TextureRect.new()
var _dust := Node2D.new()
var _look := AHEAD
var _zoom: float = ZOOM.x
var _jolt: float = 0.0         # 1 — земля вздрогнула
var _time: float = 0.0
var _sparks: Array = []

func _ready() -> void:
	_back.texture = load(ART + "back.png")
	_back.self_modulate = Color(1.5, 1.6, 1.6)   # сверху ляжет тень рассвета
	add_child(_back)
	add_child(_man)
	_man.add_child(_picture("body"))
	_face.art = ART
	_face.detail = DETAIL
	_face.spots = {}
	for name in SPOTS:
		_face.spots[name] = SPOTS[name] + IzbaFace.HERO
	_face.mirror = _build_mirror()
	_face.position = IzbaFace.NECK
	_man.add_child(_face)
	_hat.add_child(_picture("hat"))
	_face.wear(_hat)
	_face.take("curious", 0.01)
	_build_light()
	for i in SPARKS:
		_sparks.append([Vector2(randf(), randf()), randf_range(1.2, 3.2), randf() * TAU])
	get_viewport().size_changed.connect(_fit)
	_process(0.0)
	_fit()

## Ещё спокоен — лавка в глазах поднимается — «Ого!»
func play(scene: Cutscene) -> void:
	scene.clear_caption()
	create_tween().tween_property(self, "_zoom", ZOOM.y, 3.2)
	if not await _wait(scene, 0.4):
		return
	var rise := create_tween()
	rise.tween_property(_legs, "lift", ChickenLegs.STAND, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _wait(scene, 0.4):
		return
	_face.take("wow", 0.22)
	create_tween().tween_property(self, "_look", UP, 0.3)
	var hop := create_tween()
	hop.tween_property(_hat, "position:y", -13.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(_hat, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	scene.say(Story.WOW)
	Sounds.ui("Герой_ого")
	if not await _wait(scene, 0.75):
		return
	Sounds.ui("Лавка_шаг")
	_jolt = 1.0
	await _wait(scene, 1.15)

# false — нажали пробел или Esc
func _wait(scene: Cutscene, time: float) -> bool:
	return await scene.hold(time) and not scene._next

# Лавка та же, что стоит рядом с героем: маленький мир, который видно только в зрачках
func _build_mirror() -> Texture2D:
	var world := SubViewport.new()
	# точек ровно столько, сколько займёт зрачок на этом экране: крупнее — рябит
	var sharp := get_window().size.y / get_viewport_rect().size.y
	world.size = Vector2i.ONE * clampi(int(IzbaFace.MIRROR * 2.0 * ZOOM.y * sharp * 1.3), 64, MIRROR)
	world.size_2d_override = Vector2i(MIRROR, MIRROR)
	world.size_2d_override_stretch = true
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(world)
	_fill_mirror(world)
	return world.get_texture()

func _fill_mirror(world: SubViewport) -> void:
	var sky := Sprite2D.new()
	sky.texture = load(ART + "sky.png")
	sky.centered = false
	world.add_child(sky)
	var bright := CanvasModulate.new()   # в зрачке мелко: темнее — и не разглядеть
	bright.color = Color(1.9, 1.75, 1.6)
	world.add_child(bright)
	var ground := Node2D.new()   # ножкам нужна земля под лавкой
	world.add_child(ground)
	var visual := Node2D.new()
	visual.position = HUT_AT
	visual.scale = Vector2.ONE * HUT
	ground.add_child(visual)
	_legs = ChickenLegs.new()
	visual.add_child(_legs)
	for layer in ["back", "inside", "", "front", "light"]:
		var part := Sprite2D.new()
		part.scale = Vector2(0.5, 0.5)
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if layer == "":            # лавочник в окне
			part.texture = load("res://Assets/World/Shop/keeper.png")
			part.position = Vector2(0, -101)
			part.scale = Vector2(-0.215, 0.215)
		else:
			var path := "res://Assets/World/Shop/shop%d_%s.png" % [level, layer]
			var translated := path.replace(".png", "_%s.png" % Lang.now)
			part.texture = load(translated if ResourceLoader.exists(translated) else path)
			part.centered = false
			part.offset = -Vector2(300, 530) * 2.0   # shop_visual.gd, ORIGIN
		visual.add_child(part)

# Насколько светло на лице от того, на что глядит: 0..1
func _glow() -> float:
	return _legs.lift / ChickenLegs.STAND

# Рассвет: с одной стороны холодная тень, с другой, где лавка, тёплый свет её окон
func _build_light() -> void:
	_shade.texture = _gradient([0.0, 0.5, 1.0], [Color(0.486, 0.416, 0.549), Color(0.788, 0.627, 0.557), Color(1.0, 0.886, 0.737)])
	_shade.material = CanvasItemMaterial.new()
	_shade.material.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_warm.texture = GasCloud.soft_circle()
	_warm.material = CanvasItemMaterial.new()
	_warm.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_warm.scale = Vector2.ONE * 13.0
	_edge.texture = _gradient([0.0, 0.55, 1.0], [Color(0.03, 0.015, 0.04, 0.0), Color(0.03, 0.015, 0.04, 0.0), Color(0.03, 0.015, 0.04, 0.78)])
	_edge.texture.fill = GradientTexture2D.FILL_RADIAL
	_edge.texture.fill_from = Vector2(0.5, 0.5)
	_edge.texture.fill_to = Vector2(1.08, 0.5)
	_dust.draw.connect(_draw_dust)
	for node in [_shade, _warm, _edge, _dust]:
		add_child(node)

func _gradient(at: Array, colors: Array) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array(at)
	texture.gradient.colors = PackedColorArray(colors)
	return texture

func _picture(name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + name + ".png")
	sprite.centered = false
	sprite.scale = Vector2.ONE / DETAIL
	sprite.position = SPOTS[name]
	return sprite

# На любом экране лицо посередине, лес и свет — от края до края
func _fit() -> void:
	var view := get_viewport_rect().size
	for sheet in [_shade, _edge]:
		sheet.size = view
	var left := Global.extra_view().x / 2.0
	_shade.texture.fill_from = Vector2((left + 330.0) / view.x, 0.0)
	_shade.texture.fill_to = Vector2((left + 940.0) / view.x, 0.0)
	_warm.position = Global.extra_view() / 2.0 + Vector2(1000, 330)

func _process(delta: float) -> void:
	_time += delta
	_jolt = move_toward(_jolt, 0.0, delta * 2.6)
	var shake := Vector2(0, 11.0 * _jolt * sin(_time * 52.0))
	var view := get_viewport_rect().size
	_man.position = Global.extra_view() / 2.0 + AT + shake
	_man.scale = Vector2.ONE * _zoom
	_face.rotation = deg_to_rad(_face.now.tilt) + 0.01 * sin(_time * 1.3)
	_face.position = IzbaFace.NECK + Vector2(0, _face.now.dy - 1.2 * sin(_time * 2.4))
	for i in 2:
		_face.look[i] = _look
	_back.position = view / 2.0 + shake * 0.4
	var size := _back.texture.get_size()
	_back.scale = Vector2.ONE * maxf(view.x / size.x, (view.y - 2.0 * Cutscene.BAR) / size.y) * (1.02 + (_zoom - ZOOM.x) * 0.12)
	# огоньки в окне лавки дрожат и на его лице
	_warm.modulate = Color(1.0, 0.55, 0.2, 0.30 + 0.05 * sin(_time * 7.0) + 0.03 * sin(_time * 11.3) + 0.12 * _glow())
	_dust.queue_redraw()

func _draw_dust() -> void:
	var view := get_viewport_rect().size
	for spark in _sparks:
		var at: Vector2 = spark[0] * view + Vector2(sin(_time * 0.7 + spark[2]) * 22.0, -_time * 9.0)
		var shine := 0.35 + 0.25 * sin(_time * 1.8 + spark[2])
		_dust.draw_circle(at, spark[1] * 2.2, Color(1.0, 0.78, 0.42, shine * 0.3))
		_dust.draw_circle(at, spark[1], Color(1.0, 0.82, 0.5, shine))
