class_name HutWalk
extends Node
## Избушка слышит костяной свисток. Свистнет Баба-яга — лавка встаёт и идёт к ней (call_to).
## Свистнет Лукьян — останавливается в раздумье (doubt). Яге помешали или началась осада — идёт домой (release).
## Когда кто свистит, решает swamp.gd.

signal reached                 # дошла до Яги

enum State { HOME, RISE, GO, DOUBT, VISIT, BACK }

const PACE := 105.0            # к Яге идёт нехотя
const PACE_HOME := 165.0
const SPEED_UP := 90.0
const CLOSE := 235.0           # так близко подходит
const DOUBT_TIME := 3.2
const VISIT_TIME := 1.6
const BOB := 10.0
const FED_PACE := 0.6          # сытая идёт к Яге медленнее
const FED_DOUBT := 1.5         # и дольше раздумывает
const BALK := Vector2(3.2, 1.3)  # через сколько секунд упирается и на сколько

var state: State = State.HOME
var fed: bool = false          # накормили покупным грибом (morning_treat.gd)
var _shop: Node2D
var _legs: ChickenLegs
var _home: float
var _target: Node2D
var _pace: float = 0.0
var _left: float = 0.0
var _time: float = 0.0

func _ready() -> void:
	_shop = Signals.shop
	_legs = _shop.legs
	_home = _shop.global_position.x

func away() -> bool:
	return state != State.HOME

## Идёт к Яге или вот-вот пойдёт
func coming() -> bool:
	return state in [State.RISE, State.GO, State.DOUBT]

func call_to(target: Node2D) -> void:
	if coming():
		return
	_target = target
	if state == State.HOME:
		state = State.RISE
		_legs.stomped.connect(_on_stomp)
		_legs.facing = signf(target.global_position.x - _shop.global_position.x)
		await _shop.stand_up(0.9)
		if state == State.RISE:
			state = State.GO
	else:
		state = State.GO

## Свистнул Лукьян: остановилась и поворачивается то к нему, то к Яге
func doubt() -> void:
	if state == State.GO or state == State.DOUBT:
		state = State.DOUBT
		_left = DOUBT_TIME * (FED_DOUBT if fed else 1.0)
		Sounds.play("Лавка_скрип", _shop.global_position, 0.05, 1.1)

func release() -> void:
	_target = null
	if state != State.HOME:
		state = State.BACK   # встаёт с места уже к дому

func _process(delta: float) -> void:
	if state == State.HOME or state == State.RISE:
		return
	_time += delta
	if state != State.BACK and not is_instance_valid(_target):
		release()
	match state:
		State.GO:
			var gap := _target.global_position.x - _shop.global_position.x
			if absf(gap) <= CLOSE:
				state = State.VISIT
				_left = VISIT_TIME
				reached.emit()
			elif fed and fmod(_time, BALK.x + BALK.y) > BALK.x:
				_stand(delta)
				_legs.wiggle = 1.0
			else:
				_legs.wiggle = 0.0
				_step(signf(gap), PACE * (FED_PACE if fed else 1.0), delta)
		State.DOUBT, State.VISIT:
			_stand(delta)
			_left -= delta
			if state == State.DOUBT:
				_legs.wiggle = 1.0
			if _left <= 0.0:
				_legs.wiggle = 0.0
				state = State.GO if state == State.DOUBT else State.BACK
		State.BACK:
			_legs.wiggle = 0.0
			var gap := _home - _shop.global_position.x
			if absf(gap) <= maxf(PACE_HOME * delta, 2.0):
				_sit_down()
			else:
				_step(signf(gap), PACE_HOME, delta)

func _step(side: float, pace: float, delta: float) -> void:
	if _legs.facing != side:   # разворачивается на месте
		_legs.facing = side
		_pace = 0.0
	_legs.walking = true
	_pace = move_toward(_pace, pace, SPEED_UP * delta)
	_shop.global_position.x += side * _pace * delta
	_legs.lift = lerpf(_legs.lift, ChickenLegs.STAND + sin(_time * TAU / (ChickenLegs.STEP_TIME * 2.0)) * BOB, minf(delta * 10.0, 1.0))

func _stand(delta: float) -> void:
	_pace = 0.0
	_legs.walking = false
	_legs.lift = lerpf(_legs.lift, ChickenLegs.STAND * (0.92 + 0.05 * sin(_time * 5.0)), minf(delta * 8.0, 1.0))

func _sit_down() -> void:
	state = State.HOME
	_pace = 0.0
	_shop.global_position.x = _home
	_legs.walking = false
	_legs.stomped.disconnect(_on_stomp)
	_legs.plant()
	_shop.sit_down()

func _on_stomp(at: Vector2) -> void:
	Sounds.play("Лавка_шаг", at, 0.08)
	Juice.spray(at, Spray.DUST, 6, Vector2.UP)
	Juice.shake_at(at, 0.06)
