class_name WoodSign
extends Control
## Вывеска в лесу: столбы, перекладина, фонари и верёвки между досками.
## Доски — соседние узлы, вывеска рисуется под ними и прячется вместе с ними.

const TILT := -1.3        # наклон перекладины в градусах
const POST := 30.0        # толщина бревна

var ground: float = 0.0   ## где столбы входят в землю. 0 — уходят за край экрана
var lush: bool = false    ## трава и мухоморы у столбов
var _title: WoodLabel
var _boards: Node         # у кого искать доски
var _time: float = randf() * 10.0

func setup(title: WoodLabel, boards: Node) -> void:
	_title = title
	_boards = boards

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_time += delta
	visible = _title.is_visible_in_tree()
	queue_redraw()

func _draw() -> void:
	var head := _title.board_rect()
	var top := _title.global_position + _title.size / 2.0 - global_position
	var bottom := ground if ground > 0.0 else size.y + 40.0
	var posts := _half_width() + 34.0
	for side in [-1.0, 1.0]:
		var x: float = top.x + side * posts
		Wood.board(self, "log", Vector2(x, (top.y + bottom) / 2.0), Vector2(bottom - top.y, POST), PI / 2.0 + side * 0.008)
		if lush:
			_grow(x, side)
	var beam := maxf(head.size.x + 96.0, posts * 2.0 + 70.0)
	Wood.board(self, "log", top, Vector2(beam, POST), deg_to_rad(TILT))
	for side in [-1.0, 1.0]:
		var end := top + Vector2(side * (beam / 2.0 - 18.0), 0).rotated(deg_to_rad(TILT))
		Wood.picture(self, "vine_0", end + Vector2(side * 10.0, 38.0))
		_draw_lantern(end - Vector2(side * 10.0, 0.0), side)
	_draw_ropes(top, head.size)

func _draw_lantern(hook: Vector2, side: float) -> void:
	var swing := sin(_time * 1.3 + side) * 0.06
	var flame := 1.0 + 0.1 * sin(_time * 7.0 + side) + 0.07 * sin(_time * 17.3 + side * 2.0)
	var center := hook + Vector2(0, 46.0).rotated(swing)
	Wood.glow(self, center + Vector2(0, 14), Vector2(300, 300) * flame, Color(Wood.FIRE, 0.42))
	Wood.picture(self, "lantern", center, 1.3, swing)
	Wood.glow(self, center + Vector2(0, 12), Vector2(90, 90) * flame, Color(1.0, 0.85, 0.5, 0.5))

func _hangs(board: Node) -> bool:
	return (board is WoodButton or board is WoodPaper or (board is WoodLabel and board.on_board and board != _title)) and board.visible

func _size_of(board: Control) -> Vector2:
	return board.board_rect().size if board is WoodLabel else board.size

# Столбы стоят сразу за самой широкой доской
func _half_width() -> float:
	var widest := 0.0
	for board in _boards.get_children():
		if _hangs(board):
			widest = maxf(widest, _size_of(board).x)
	return minf(widest, size.x - 190.0) / 2.0

# Верёвки от вывески к первой доске и дальше от доски к доске
func _draw_ropes(from: Vector2, from_size: Vector2) -> void:
	var turn := deg_to_rad(TILT)
	var first := true
	for board in _boards.get_children():
		if not _hangs(board):
			continue
		var to_size := _size_of(board)
		var to: Vector2 = board.global_position + board.size / 2.0 - global_position
		var to_turn: float = board.angle() if board is WoodButton else 0.0
		var half := minf(from_size.x, to_size.x) / 2.0 - 32.0
		for side in [-1.0, 1.0]:
			Wood.rope(self, from + Vector2(side * half, from_size.y / 2.0 - 12.0).rotated(turn),
				to + Vector2(side * (half if first else to_size.x / 2.0 - 32.0), 10.0 - to_size.y / 2.0).rotated(to_turn))
		first = false
		from = to
		from_size = to_size
		turn = to_turn

func _grow(x: float, side: float) -> void:
	Wood.picture(self, "grass", Vector2(x, ground - 12.0), 1.0)
	Wood.picture(self, "mushroom", Vector2(x + side * 50.0, ground - 22.0), 1.5 if side < 0.0 else 1.2, side * 0.1)
	Wood.picture(self, "mushroom", Vector2(x + side * 24.0, ground - 10.0), 0.9, -side * 0.14)
	Wood.picture(self, "mushroom", Vector2(x + side * 24.0, 330.0 if side < 0.0 else 460.0), 0.6, side * 0.7)
