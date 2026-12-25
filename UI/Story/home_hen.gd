class_name HomeHen
extends Node2D
## Курочка во дворе Лукьяна: бродит перед забором, клюёт, поглядывает по сторонам. Кроме красоты, ни на что не влияет.
## Части рисует tools/home/home_generator.py, места частей — SPOTS в home_scene.gd.

const NECK := Vector2(9, -25)    # вокруг чего кивает голова
const HIP := Vector2(0, -13)
const PACE := 34.0
const HURRY := 190.0             # испугалась облачка пыли
const PECK := 1.8                # на столько опускается голова: клюв у самой травы
const SIZE := 1.05

enum {LOOK, WALK, PECKING, SCARED}

var kind: int = 0                # белая или рябая
var from: float = 0.0            # где ей гулять
var to: float = 0.0
var _state: int = LOOK
var _left: float = 1.0
var _goal: float = 0.0
var _time: float = randf() * 9.0
var _step: float = 0.0
var _down: float = 0.0           # 1 — голова у земли
var _hop: float = 0.0
var _all := Node2D.new()
var _torso := Node2D.new()
var _head := Node2D.new()
var _legs: Array[Node2D] = []

func _ready() -> void:
	add_child(_all)
	_all.scale = Vector2.ONE * SIZE
	for x in [-4.0, 4.0]:
		var leg := Node2D.new()
		leg.position = HIP + Vector2(x, 0)
		_part("hen_leg", leg, HIP)
		_all.add_child(leg)
		_legs.append(leg)
	_torso.position = HIP
	_all.add_child(_torso)
	_head.position = NECK - HIP
	_part("hen_%d_head" % kind, _head, NECK)
	_torso.add_child(_head)
	_part("hen_%d_body" % kind, _torso, HIP)
	_goal = position.x

func _part(name: String, parent: Node2D, pivot: Vector2) -> void:
	var spot: Array = HomeScene.SPOTS[name]
	var sprite := Sprite2D.new()
	sprite.texture = load(HomeScene.ART % name)
	sprite.centered = false
	sprite.position = Vector2(spot[0], spot[1]) - pivot
	sprite.scale = Vector2.ONE / spot[2]
	parent.add_child(sprite)

## Выскочила из облачка пыли и отбежала сюда
func scare(goal: float) -> void:
	_state = SCARED
	_goal = goal

func _next() -> void:
	match randi() % 5:
		0:
			_state = LOOK
			_left = randf_range(0.7, 1.6)
		1, 2:
			_state = WALK
			_goal = randf_range(from, to)
			if absf(_goal - position.x) > 110.0:   # недалеко
				_goal = position.x + signf(_goal - position.x) * randf_range(40.0, 110.0)
		_:
			_state = PECKING
			_left = randf_range(1.4, 3.2)

func _process(delta: float) -> void:
	_time += delta
	var wanted := 0.0
	var pace := 0.0
	match _state:
		LOOK:
			_left -= delta
		PECKING:
			_left -= delta
			wanted = 1.0 if fmod(_time, 0.62) < 0.36 else 0.55   # клюёт раз за разом, не разгибаясь
		WALK, SCARED:
			pace = HURRY if _state == SCARED else PACE
			_all.scale.x = SIZE * (signf(_goal - position.x) if absf(_goal - position.x) > 0.5 else signf(_all.scale.x))
			position.x = move_toward(position.x, _goal, pace * delta)
			if position.x == _goal:
				_left = 0.0
	if _left <= 0.0 and (_state in [LOOK, PECKING] or position.x == _goal):
		_next()
	_down = lerpf(_down, wanted, 1.0 - exp(-delta * 16.0))
	_step += pace * delta * 0.17
	_hop = absf(sin(_step)) * (7.0 if pace > PACE else 0.8) if pace > 0.0 else 0.0
	_all.position.y = -_hop
	_torso.rotation = 0.23 * _down + (0.09 * sin(_step * 2.0) if pace > PACE else 0.0)
	# на ходу голова кивает, на месте — вертится рывками
	var nod := 0.1 * sin(_step * 2.0) if pace > 0.0 else 0.09 * signf(sin(_time * 1.7)) * (1.0 - _down)
	_head.rotation = PECK * _down + nod
	for i in 2:
		_legs[i].rotation = 0.55 * sin(_step + i * PI) if pace > 0.0 else 0.0
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 20.0, Color(0.086, 0.141, 0.059, 0.47), true, -1.0, true)
