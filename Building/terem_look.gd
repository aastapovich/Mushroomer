class_name TeremLook
extends Node2D
## Терем хромого Короля (второй уровень): картинки, места двери, трубы и сердца, живые огни и дым.
## Бой, бомбы и награды — общие, в monster_hous.gd. Картинки и числа — из tools/kinghouse/king_house_generator.py.
## Рисует в единицах эскиза: ноль на земле посередине дома.

const ART := "res://Assets/World/Decor/KingHouse/%s.png"
const SIZE := 1.18                      # точек игры в единице эскиза
const PX := 2.2                         # точек картинки в единице эскиза
const GROUND := 143.0                   # от середины дома до земли
const HOUSE_MID := Vector2(-30, -214)   # середины картинок
const TREE_MID := Vector2(0, -216)
const STUMP_MID := Vector2(0, -66)
const TREE_X := 480.0                   # дерево стоит со стороны лавки
const HOLLOW := -86.0                   # дупло с сердцем
const DOOR := Vector2(47, -22)
const CHIMNEY := Vector2(148, -270)
const WINDOW := Vector2(-52, -76)       # нижнее окно
const TILT := deg_to_rad(-4.0)          # верхний ярус накренён вокруг этой точки
const HINGE := Vector2(0, -160)
const FIRE := Color(1.0, 0.42, 0.12)
const SWAMP := Color(0.25, 0.9, 0.55)

var _time: float = randf() * 10.0
var _glow := Node2D.new()
var _soft := GradientTexture2D.new()    # мягкое пятно света
var _smoke: Array = []                  # [где, возраст, размер]
var _next_puff: float = 0.0

static func _at(unit: Vector2) -> Vector2:
	return unit * SIZE + Vector2(0, GROUND)

## Переодевает дом монстров в терем
static func dress(house: Node2D) -> void:
	var body: AnimatedSprite2D = house.get_node("AnimatedSprite2D")
	var frames := SpriteFrames.new()
	frames.add_animation("damage")
	frames.add_frame("damage", load(ART % "flash"))
	frames.add_frame("default", load(ART % "house"))
	body.sprite_frames = frames
	body.position = _at(HOUSE_MID)
	house._house_scale = Vector2.ONE * SIZE / PX
	body.scale = house._house_scale
	house._door.x = DOOR.x * SIZE
	house._chimney_at = _at(CHIMNEY)
	house.get_node("Light/PointLight2D").position = _at(WINDOW)
	var inside := TeremInside.new()
	house._inside.free()
	house._inside = inside
	var look := TeremLook.new()
	look.scale = Vector2.ONE * PX
	look.position = -HOUSE_MID * PX
	body.add_child(look)
	# дерево переезжает на другую сторону, и сердце бьётся в дупле
	var tree: Sprite2D = house.get_node("Sprite2D")
	tree.texture = load(ART % "tree")
	tree.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tree.scale = Vector2.ONE * SIZE / PX
	tree.position = _at(TREE_MID) + Vector2(TREE_X, 0)
	tree.modulate = Color(0.85, 0.9, 0.88)
	house._tree.roots = -TREE_MID.y * SIZE
	house._tree.crown = Rect2(-185.0, -215.0, 370.0, 190.0)
	var heart := Vector2(TREE_X, _at(Vector2(0, HOLLOW)).y)
	house.get_node("Effects").position = heart - house.heart_at
	house.heart_at = heart
	var hurt: Area2D = house.get_node("AtackDirection/DamageBox/HurtBox")
	hurt.position = Vector2(TREE_X, 60.0)
	hurt.get_child(0).shape.size.y = 100.0
	house.get_node("DamageText").position.y = -418.0  # над короной, а не поверх знамени
	house.get_node("AnimatedOnOff").position.x = TREE_X * 0.55

## Руины и пень на месте терема
static func dress_ruins(crash: Node2D) -> void:
	for pair in [["Home", "ruins", HOUSE_MID, 0.0], ["Sprite", "stump", STUMP_MID, TREE_X]]:
		var picture: Sprite2D = crash.get_node(pair[0])
		picture.texture = load(ART % pair[1])
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.scale = Vector2.ONE * SIZE / PX
		picture.position = _at(pair[2]) + Vector2(pair[3], 0)
	crash.get_node("WoodLight").position.x = TREE_X + 384.0  # огонёк внутри сдвинут на 384 влево
	crash.get_node("AnimatedSprite2D").position = _at(Vector2(47, -44))
	crash.get_node("AnimatedSprite2D").z_index = -1

func _ready() -> void:
	var light := CanvasItemMaterial.new()
	light.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = light
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	_soft.gradient = Gradient.new()
	_soft.gradient.set_color(0, Color.WHITE)
	_soft.gradient.set_color(1, Color(1, 1, 1, 0))
	_soft.gradient.add_point(0.45, Color(1, 1, 1, 0.3))
	_glow.draw.connect(_draw_glow)
	add_child(_glow)

func _process(delta: float) -> void:
	_time += delta
	_next_puff -= delta
	if _next_puff <= 0.0:
		_next_puff = randf_range(0.35, 0.6)
		_smoke.append([CHIMNEY + Vector2(randf_range(-4, 4), 0), 0.0, randf_range(0.8, 1.2)])
	for puff in _smoke:
		puff[1] += delta / 3.4
		puff[0] += Vector2(9.0 + 16.0 * puff[1] + sin(_time * 1.3) * 5.0, -30.0) * delta
	_smoke = _smoke.filter(func(puff): return puff[1] < 1.0)
	queue_redraw()
	_glow.queue_redraw()

func _draw() -> void:
	for puff in _smoke:
		var k: float = puff[1]
		var size: float = (6.0 + 15.0 * k) * puff[2]
		var alpha := minf(k * 8.0, 1.0) * (1.0 - k)
		draw_circle(puff[0], size, Color(0.33, 0.46, 0.35, 0.38 * alpha))
		draw_circle(puff[0] - Vector2(size, size) * 0.3, size * 0.55, Color(0.61, 0.75, 0.55, 0.3 * alpha))

# Ночь огней не гасит: окна, глаза лося, фонарь и дверь
func _draw_glow() -> void:
	var fire := 0.7 + 0.14 * sin(_time * 6.1) + 0.1 * sin(_time * 10.7 + 1.0)
	_halo(WINDOW, 40.0, FIRE, 0.3 * fire)
	_halo(DOOR + Vector2(0, -22), 34.0, FIRE, 0.12 * fire)
	for x in [-58.0, 62.0]:
		_halo(HINGE + (Vector2(x, -222) - HINGE).rotated(TILT), 38.0, FIRE, 0.3 * (0.75 + 0.25 * sin(_time * 5.3 + x)))
	var stare := 0.35 + 0.35 * maxf(0.0, sin(_time * 1.1))
	for x in [40.6, 53.4]:
		_halo(Vector2(x, -138), 9.0, Color(1.0, 0.25, 0.1), stare)
	_halo(Vector2(122, -82), 44.0 + 4.0 * sin(_time * 2.3), SWAMP, 0.32 + 0.1 * sin(_time * 3.1))

func _halo(at: Vector2, size: float, color: Color, power: float) -> void:
	size *= 1.3
	_glow.draw_texture_rect(_soft, Rect2(at - Vector2(size, size), Vector2(size, size) * 2.0), false, Color(color, power))
