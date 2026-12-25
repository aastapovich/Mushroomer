class_name HeartTree
extends Node2D
## Дерево с сердцем дома монстров оживает: от удара шатается, роняет листву, из-под коры летят зелёные искры.
## Пока сердце не нашли, стоит как обычное: выдавать его раньше времени нельзя.
## Чем ближе дом к гибели, тем сильнее дерево качает и тем гуще сыплется листва.

const GREEN := Color(0.4, 1.0, 0.5)
const STIFF := 95.0            # упругость ствола: больше — быстрее качается
const DAMPING := 2.6           # как скоро успокаивается
const PUSH := 0.42             # толчок от одного удара
const MAX_LEAN := 0.06         # сильнее не наклонится (радианы)
const USUAL := 143.0           # высота дерева первого уровня: кто выше, клонится меньше, иначе макушку мотает
const COLORS := [Color(0.5, 0.55, 0.16), Color(0.38, 0.45, 0.13), Color(0.62, 0.5, 0.15), Color(0.28, 0.6, 0.24)]
const MAX_LEAVES := 90
const LIE_TIME := 2.5          # сколько лист лежит на земле, прежде чем растаять
const SIGHT := 1300.0          # дальше от героя не трудимся: за экраном

var tree: Sprite2D
var roots: float = 143.0       # от середины картинки до земли: корни стоят, гнётся всё, что выше
var crown := Rect2(-150.0, -145.0, 290.0, 130.0)  # где листва, от середины картинки
var heart: Vector2             # где сердце (на карте)

var _home: Vector2
var _lean: float = 0.0
var _speed: float = 0.0
var _time: float = randf() * 10.0
var _leaves: Array = []        # [место, скорость падения, размер, фаза, цвет, сколько лежит]
var _next_leaf: float = 0.0
var _next_spark: float = 0.0

func _ready() -> void:
	_home = tree.position
	position = _home
	z_index = 12               # листья летят и перед героем
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # дерево колдовское: листву видно и ночью
	material = glow

## Ударили по сердцу. weak — насколько дом уже плох: 0 — цел, 1 — вот-вот рухнет
func hit(weak: float) -> void:
	var away := Juice.away_from_hero(heart)
	_speed += away * PUSH * lerpf(1.0, 1.5, weak)
	shed(roundi(lerpf(9.0, 16.0, weak)))
	Juice.spray(heart, Spray.EMBERS, 16, Vector2(-away, -0.8), GREEN)
	Juice.spray(heart + Vector2(0.0, -20.0), Spray.SOULS, 12, Vector2.UP, GREEN)

## Сердце лопнуло: дерево мотает, пока дом рушится, и листва облетает
func die() -> void:
	_speed += Juice.away_from_hero(heart) * PUSH * 3.0
	shed(45)
	Juice.spray(heart, Spray.SOULS, 40, Vector2.UP, GREEN)

func shed(count: int) -> void:
	for i in mini(count, MAX_LEAVES - _leaves.size()):
		var at := crown.position + crown.size * Vector2(randf(), randf())
		_leaves.append([at, randf_range(45.0, 95.0), randf_range(4.0, 7.5), randf() * TAU, COLORS.pick_random(), 0.0])

## Каждый кадр от дома. alive — сердце найдено и ещё бьётся
func live(delta: float, alive: bool, weak: float) -> void:
	_time += delta
	if not is_instance_valid(Signals.player) or absf(Signals.player.global_position.x - heart.x) > SIGHT:
		return
	_sway(delta, weak if alive else 0.0)
	_fall(delta)
	if not alive:
		return
	_next_leaf -= delta
	if _next_leaf <= 0.0:      # листья падают сами, у раненого чаще
		_next_leaf = randf_range(0.5, 1.4) * lerpf(1.5, 0.35, weak)
		shed(1)
	_next_spark -= delta
	if _next_spark <= 0.0:     # искры поднимаются от сердца
		_next_spark = randf_range(0.15, 0.4) * lerpf(1.5, 0.5, weak)
		Juice.spray(heart + Vector2(randf_range(-28.0, 28.0), randf_range(-15.0, 30.0)), Spray.SOULS, 1, Vector2.UP, GREEN)

# Пружина: толкнули — качнулось туда-обратно. Раненое дрожит и само
func _sway(delta: float, weak: float) -> void:
	delta = minf(delta, 0.05)
	_speed += (-STIFF * _lean - DAMPING * _speed) * delta
	_lean = clampf(_lean + _speed * delta, -MAX_LEAN, MAX_LEAN)
	var lean := _lean * minf(1.0, USUAL / roots) + weak * (0.006 * sin(_time * 2.1) + 0.003 * sin(_time * 9.0))
	tree.skew = lean
	tree.position = _home + roots * Vector2(sin(lean), 1.0 - cos(lean))

func _fall(delta: float) -> void:
	if _leaves.is_empty():
		return
	for leaf in _leaves:
		if leaf[0].y >= roots:
			leaf[5] += delta
			continue
		leaf[3] += delta * 2.6
		leaf[0] += Vector2(cos(leaf[3]) * 42.0 + _lean * 500.0, leaf[1] * (0.65 + 0.5 * absf(sin(leaf[3])))) * delta
		leaf[0].y = minf(leaf[0].y, roots)
	_leaves = _leaves.filter(func(leaf): return leaf[5] < LIE_TIME)
	queue_redraw()

# Лист — ромбик, который кувыркается: то ребром, то плашмя
func _draw() -> void:
	for leaf in _leaves:
		var long: Vector2 = Vector2.from_angle(sin(leaf[3]) * 0.9) * leaf[2]
		var wide: Vector2 = long.orthogonal() * (0.16 + 0.4 * absf(cos(leaf[3] * 1.3)))
		var color := Color(leaf[4], minf(1.0, (LIE_TIME - leaf[5]) * 1.5))
		draw_colored_polygon(PackedVector2Array([leaf[0] - long, leaf[0] + wide, leaf[0] + long, leaf[0] - wide]), color)
