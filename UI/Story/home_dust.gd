class_name HomeDust
extends Node2D
## Клубы пыли для сценки у дома: сливаются в одно облако, а вокруг летят щепки, доски, звёздочки и перья.

const ART := "res://Assets/Story/Home/%s.png"
const INK := Color(0.055, 0.031, 0.024)
# Клуб красится слоями: обводка, тень, свет. Сначала у всех обводка, потом у всех тень — поэтому края не видны
const COATS := [["puff", 1.0, Vector2.ZERO, Color(0.718, 0.624, 0.51)], ["puff", 0.86, Vector2(-0.07, -0.12), Color(0.863, 0.784, 0.659)],
	["puff_soft", 0.98, Vector2(-0.2, -0.28), Color(0.965, 0.918, 0.824)]]
const GROW := 0.16             # за сколько клуб раздувается
const FADE := 0.4              # и сдувается

var _puffs: Array = []         # [место, радиус, сколько живёт, возраст, фаза, завиток, куда плывёт]
var _bits: Array = []          # [картинка, место, скорость, угол, вращение, живёт, возраст, цвет, тяжесть]
var _art := {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for name in ["puff", "puff_soft", "curl", "plank", "splinter", "star", "feather"]:
		_art[name] = load(ART % name)

func puff(at: Vector2, radius: float, life: float, drift := Vector2.ZERO) -> void:
	_puffs.append([at, radius, life, 0.0, randf() * TAU, randf() < 0.45, drift])

func bit(art: String, at: Vector2, speed: Vector2, life: float, color := Color.WHITE, weight: float = 700.0) -> void:
	_bits.append([art, at, speed, randf() * TAU, randf_range(-9.0, 9.0), life, 0.0, color, weight])

## Исчезает сразу: сценку пропустили
func clear() -> void:
	_puffs.clear()
	_bits.clear()
	queue_redraw()

func _process(delta: float) -> void:
	if _puffs.is_empty() and _bits.is_empty():
		return
	for puff_ in _puffs:
		puff_[3] += delta
	for bit_ in _bits:
		bit_[6] += delta
		bit_[2].y += bit_[8] * delta
		if bit_[0] == "feather":
			bit_[2] *= exp(-delta * 2.2)   # перо не падает, а плывёт
		bit_[1] += bit_[2] * delta
		bit_[3] += bit_[4] * delta
	_puffs = _puffs.filter(func(p): return p[3] < p[2])
	_bits = _bits.filter(func(b): return b[6] < b[5])
	queue_redraw()

func _draw() -> void:
	var now := []                      # [место, радиус, завиток]
	for p in _puffs:
		var size: float = p[1] * minf(minf(p[3] / GROW, (p[2] - p[3]) / FADE), 1.0) * (1.0 + 0.09 * sin(p[3] * 11.0 + p[4]))
		now.append([p[0] + p[6] * p[3] + Vector2(cos(p[3] * 7.0 + p[4]), sin(p[3] * 8.0 + p[4])) * p[1] * 0.07, size, p[5]])
	for p in now:
		_disc("puff", p[0], p[1] + 2.6, INK)
	for coat in COATS:
		for p in now:
			_disc(coat[0], p[0] + coat[2] * p[1], p[1] * coat[1], coat[3])
	for p in now:
		if p[2]:
			_disc("curl", p[0] - Vector2.ONE * maxf(p[1] - 42.0, 0.0) * 0.5, minf(p[1], 42.0), Color.WHITE)
	for b in _bits:
		draw_set_transform(b[1], b[3], Vector2.ONE * (1.0 if b[0] == "feather" else 0.5) * (0.33 if b[0] == "feather" else 1.0))
		draw_texture(_art[b[0]], -_art[b[0]].get_size() / 2.0, Color(b[7], minf((b[5] - b[6]) / 0.25, 1.0)))
	draw_set_transform(Vector2.ZERO)

# На картинке круг занимает 60 точек из 64
func _disc(art: String, at: Vector2, radius: float, color: Color) -> void:
	var half := Vector2.ONE * radius * 32.0 / 30.0
	draw_texture_rect(_art[art], Rect2(at - half, half * 2.0), false, color)
