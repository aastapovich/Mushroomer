class_name RoundStrike
extends Node2D
## Круговой удар: палка очерчивает вокруг героя светлый круг. Видно сбоку, поэтому он сплюснут:
## дальняя дуга проходит за героем, ближняя — перед ним. Кого бьёт, решает player.gd.

const SIZE := Vector2(126.0, 40.0)
const WAIST := Vector2(0, -16)  # круг на высоте палки
const TIME := 0.2              # столько палка летит по кругу
const FADE := 0.16             # и столько круг тает
const STEPS := 72
const SOFT := 0.014            # край клинка размыт на столько: без зубчиков
const LONG := 0.8              # какую долю круга занимает след
const WIDE := 0.36             # ширина клинка в самом широком месте, в долях круга
const PEAK := 0.84             # и где оно
const RIM := 0.96
const SPARKS := 46              # сколько раз за круг с палки что-то слетает
const START := 0.12               # от конца палки перед собой — ближней стороной за спину и дальней обратно
const GLOW := Color(0.86, 0.94, 1.0)

var turn: float = 0.0          # сколько круга уже пройдено, 0..1
var fade: float = 1.0
var hero: Node2D
var side: float = 1.0
var _age: float = 0.0
var _halves: Array[Node2D] = []
var _sparks := RoundSparks.new()   # остаётся в мире, когда круг уже растаял
var _shed: float = 0.0             # с какой части круга звёздочки уже слетели

static func add(who: Node2D, facing: float) -> RoundStrike:
	var fx := RoundStrike.new()
	fx.hero = who
	fx.side = facing
	who.get_parent().add_child(fx)
	fx.global_position = who.global_position + WAIST
	who.get_parent().add_child(fx._sparks)
	return fx

func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for near in [false, true]:
		var half := Node2D.new()
		half.z_index = 12 if near else -1
		half.material = glow
		half.draw.connect(_draw_half.bind(half, near))
		half.scale.x = side
		half.rotation = -0.07 * side
		add_child(half)
		_halves.append(half)

func _process(delta: float) -> void:
	_age += delta
	turn = minf(_age / TIME, 1.0)
	fade = 1.0 - smoothstep(TIME, TIME + FADE, _age)
	if fade == 0.0:
		queue_free()
		return
	if is_instance_valid(hero):
		global_position = hero.global_position + WAIST
	for half in _halves:
		half.queue_redraw()
	_shed_sparks()

# С острия слетают звёздочки, а под ним клубится пыль
func _shed_sparks() -> void:
	while _shed < turn:
		_shed += 1.0 / SPARKS
		var a := START + _shed * TAU * 1.04
		var out := Vector2(cos(a) * side, sin(a) * 0.32)
		var way := Vector2(-sin(a) * side, cos(a) * 0.32)
		var edge := _point(a, randf_range(0.82, 1.02))
		_sparks.shed(global_position + Vector2(edge.x * side, edge.y), way, out)
		if sin(a) > -0.3:
			_sparks.dust(Vector2(global_position.x + edge.x * side, Gib.GROUND - randf_range(2.0, 10.0)), out)
	_sparks.spent = turn >= 1.0

func _exit_tree() -> void:
	_sparks.spent = true

func _point(a: float, share: float) -> Vector2:
	return Vector2(cos(a) * SIZE.x * share, sin(a) * SIZE.y * share)

func _draw_half(half: Node2D, near: bool) -> void:
	var head := START + turn * TAU * 1.04
	var tail := maxf(head - TAU * LONG, START)
	if near:   # дымка поверх героя: что он делает руками, не разглядеть
		for i in STEPS:
			var a := TAU * i / STEPS
			var b := TAU * (i + 1) / STEPS
			var mist := fade * smoothstep(0.0, 0.3, turn)
			_strip(half, a, b, 0.98, 0.0, 0.98, 0.0, Color(GLOW, 0.12 * mist), Color(GLOW, 0.12 * mist), Color(GLOW, 0.85 * mist), Color(GLOW, 0.85 * mist))
	for i in STEPS:
		var sa := float(i) / STEPS
		var sb := float(i + 1) / STEPS
		var a := lerpf(tail, head, sa)
		var b := lerpf(tail, head, sb)
		if (sin((a + b) / 2.0) > 0.0) != near:
			continue
		var wa := _wide(sa)
		var wb := _wide(sb)
		var la := smoothstep(0.0, 0.25, sa) * fade
		var lb := smoothstep(0.0, 0.25, sb) * fade
		# ореол снаружи, белый клинок, за ним тающий шлейф внутрь круга
		_strip(half, a, b, RIM + 0.05 + wa * 0.55, RIM, RIM + 0.05 + wb * 0.55, RIM, Color(GLOW, 0.0), Color(GLOW, 0.0), Color(GLOW, 0.55 * la), Color(GLOW, 0.55 * lb))
		_strip(half, a, b, RIM - wa, RIM - wa - 0.38 * la, RIM - wb, RIM - wb - 0.38 * lb, Color(GLOW, 0.6 * la), Color(GLOW, 0.6 * lb), Color(GLOW, 0.0), Color(GLOW, 0.0))
		var clear_a := Color(1, 1, 1, 0.45 * la)
		var clear_b := Color(1, 1, 1, 0.45 * lb)
		_strip(half, a, b, RIM + wa * 0.22 + SOFT, RIM + wa * 0.22, RIM + wb * 0.22 + SOFT, RIM + wb * 0.22, clear_a, clear_b, Color(1, 1, 1, la), Color(1, 1, 1, lb))
		_strip(half, a, b, RIM - wa, RIM - wa - SOFT, RIM - wb, RIM - wb - SOFT, Color(1, 1, 1, la), Color(1, 1, 1, lb), clear_a, clear_b)
		_strip(half, a, b, RIM + wa * 0.22, RIM - wa, RIM + wb * 0.22, RIM - wb, Color(1, 1, 1, la), Color(1, 1, 1, lb), Color(1, 1, 1, la), Color(1, 1, 1, lb))

# Клинок: от хвоста тонкий, к голове шире и сходится в остриё
func _wide(share: float) -> float:
	return WIDE * pow(share / PEAK, 1.7) if share < PEAK else WIDE * pow((1.0 - share) / (1.0 - PEAK), 0.8)

func _strip(half: Node2D, a: float, b: float, oa: float, ia: float, ob: float, ib: float, coa: Color, cob: Color, cia: Color, cib: Color) -> void:
	if oa - ia < 0.001 and ob - ib < 0.001:
		return
	var v := [_point(a, oa), _point(b, ob), _point(b, ib), _point(a, ia)]
	var c := [coa, cob, cib, cia]
	for t in [[0, 1, 2], [0, 2, 3]]:   # по треугольнику: у острия четырёхугольник вырождается
		half.draw_primitive(PackedVector2Array(t.map(func(n): return v[n])), PackedColorArray(t.map(func(n): return c[n])), PackedVector2Array())
