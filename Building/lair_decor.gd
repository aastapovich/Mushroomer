class_name LairDecor
extends Node2D
## Королевское убранство логова: корона на крыше, рваные знамёна, паутина,
## колья с черепами и красный свет в окнах. Рисуется кодом поверх дома.
## Координаты — в сетке 235 x 268 с центром в середине дома; GRID переводит её в пиксели картинки.

const GRID := Vector2(3.0736, 2.6768)
const GLASS := [Rect2(-58.5, 36.5, 12, 21.5), Rect2(-43, 36, 15.5, 22.5), Rect2(-58.5, 63.5, 12, 20.5), Rect2(-43, 64, 15.5, 20),  # окно внизу
	Rect2(-21, -59.5, 20, 21), Rect2(-21, -33.5, 20, 20.5)]  # и на чердаке
const INK := Color(0.03, 0.03, 0.04)
const CLOTH := Color(0.42, 0.05, 0.06)
const CLOTH_DARK := Color(0.25, 0.03, 0.04)
const BONE := Color(0.72, 0.7, 0.55)
const GROUND := 131.0
const CROWN := preload("res://Assets/Enemy/SkeletonNew/crown.png")
const SKULL := preload("res://Assets/Enemy/SkeletonNew/skull.png")

var _time: float = randf() * 10.0
var _glow: Node2D

func _ready() -> void:
	scale = GRID
	_add_sprite(CROWN, Vector2(-10, -134), 0.5, -0.1)
	for stake in [[-150.0, 62.0], [-128.0, 84.0], [140.0, 70.0]]:
		_add_sprite(SKULL, Vector2(stake[0], stake[1]), 0.2, 0.0)
	# Огонь в окнах и глаза черепов ночь не гасит
	_glow = Node2D.new()
	var material_ := CanvasItemMaterial.new()
	material_.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material_.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = material_
	_glow.draw.connect(_draw_glow)
	add_child(_glow)

func _add_sprite(texture: Texture2D, at: Vector2, size: float, turn: float) -> void:
	var part := Sprite2D.new()
	part.texture = texture
	part.position = at
	part.scale = Vector2.ONE * size
	part.rotation = turn
	add_child(part)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	_glow.queue_redraw()

func _draw() -> void:
	for stake in [[-150.0, 66.0], [-128.0, 88.0], [140.0, 74.0]]:
		draw_line(Vector2(stake[0], stake[1]), Vector2(stake[0] + 2.0, GROUND), INK, 5.0, true)
	_draw_banner(-92.0, -4.0, 24.0, 92.0)
	_draw_banner(22.0, 4.0, 24.0, 92.0)
	_draw_web(Vector2(-92, 2), Vector2(1, 1))

# Знамя колышется и внизу разорвано
func _draw_banner(x: float, y: float, width: float, height: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 7:
		var k := i / 6.0
		var wave := sin(_time * 1.6 + k * 3.0 + x) * 4.0 * k
		left.append(Vector2(x + wave, y + height * k))
		right.append(Vector2(x + width + wave, y + height * k))
	var shape := left.duplicate()
	var foot := left[6]
	shape.append(foot + Vector2(width * 0.2, 12))
	shape.append(foot + Vector2(width * 0.4, -4))
	shape.append(foot + Vector2(width * 0.65, 15))
	right.reverse()
	shape.append_array(right)
	draw_colored_polygon(shape, CLOTH)
	draw_line(left[0], left[6], CLOTH_DARK, 4.0, true)
	draw_line(Vector2(x - 5, y), Vector2(x + width + 5, y), BONE, 4.0, true)
	# Знак короны
	var c := Vector2(x + width / 2.0 + sin(_time * 1.6 + 1.0 + x) * 1.4, y + 34)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 6), c + Vector2(-9, -6), c + Vector2(-4, 0),
		c + Vector2(0, -9), c + Vector2(4, 0), c + Vector2(9, -6), c + Vector2(8, 6)]), Color(0.8, 0.6, 0.2))

func _draw_web(corner: Vector2, side: Vector2) -> void:
	var color := Color(0.75, 0.8, 0.85, 0.35)
	var ends := []
	for i in 5:
		var angle := i * PI / 8.0
		ends.append(Vector2(cos(angle), sin(angle)) * side * 40.0)
		draw_line(corner, corner + ends[i], color, 1.0, true)
	for ring in [0.35, 0.6, 0.85]:
		for i in 4:
			draw_line(corner + ends[i] * ring, corner + ends[i + 1] * ring, color, 1.0, true)

func _draw_glow() -> void:
	var pulse := 0.75 + sin(_time * 2.3) * 0.15 + sin(_time * 7.1) * 0.06
	var red := Color(0.9, 0.12, 0.05, 0.55 * pulse)
	for glass in GLASS:
		_glow.draw_rect(glass, red)
	for stake in [[-150.0, 62.0], [-128.0, 84.0], [140.0, 70.0]]:
		for x in [1.0, 6.0]:
			_glow.draw_circle(Vector2(stake[0] + x, stake[1] + 1.0), 1.8, Color(1.0, 0.3, 0.1, pulse))
