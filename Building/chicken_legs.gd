class_name ChickenLegs
extends Node2D
## Курьи ножки лавки. Висят под её рисунком (Visual) и рисуются позади стен: пока лавка стоит
## на земле, их не видно. lift — на сколько поднята лавка, ножки сами сгибаются под эту высоту.
## Ходьба: лавку двигают снаружи, а ножки переставляют лапы, когда те отстали от тела.
## Картинки — tools/shop/chicken_legs.py, единицы те же, что у рисунка лавки.

const ART := "res://Assets/World/Shop/legs_%s.png"
const PX := 0.5                # картинки вдвое крупнее
const PIVOTS := {"thigh": Vector2(47, 10), "shank": Vector2(23, 10), "foot": Vector2(64, 26)}
const THIGH := 110.0
const SHANK := 150.0
const SOLE := 30.0             # сустав лапы над землёй
const HIPS := [-72.0, 72.0]    # где ножки крепятся к полу
const HIP_Y := -24.0           # чуть выше пола: верх бедра прячется за стеной
const STAND := 200.0           # на такую высоту лавка встаёт
const STRIDE := 120.0          # длина шага
const STEP_TIME := 0.34
const STEP_UP := 46.0          # как высоко поднимается лапа
const KICK_TIME := 0.75        # пинок: отвела, ударила, поставила
const KICK_HIT := 0.42         # в какой его доле удар
const KICK_FAR := 205.0        # докуда достаёт лапа от середины лавки
const KICK_UP := 62.0

var lift: float = 0.0:
	set(value):
		lift = value
		_visual.position.y = _rest_y - lift * _visual.scale.y
		visible = lift > 1.0
var facing: float = 1.0        # куда смотрят пальцы
var walking: bool = false
var wiggle: float = 0.0        # пальцы скребут землю: 0..1

var _visual: Node2D
var _rest_y: float
var _feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]   # где стоят лапы, в глобальных координатах
var _steps: Array[float] = [-1.0, -1.0]                    # сколько идёт шаг, -1 — лапа стоит
var _from: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _to: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _bones := []               # [бедро, цевка, лапа] для каждой ножки
var _time: float = 0.0
var _kick: float = -1.0        # сколько идёт пинок, -1 — не пинает
var _kick_leg: int = 0

signal stomped(at: Vector2)    # лапа встала на землю
signal kicked(side: float, at: Vector2)   # лапа долетела до врага

func _ready() -> void:
	_visual = get_parent()
	_rest_y = _visual.position.y
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in HIPS.size():
		var leg := []
		for part in ["foot", "shank", "thigh"]:
			var sprite := Sprite2D.new()
			sprite.texture = load(ART % part)
			sprite.centered = false
			sprite.offset = -PIVOTS[part] / PX
			sprite.scale = Vector2.ONE * PX
			add_child(sprite)
			leg.append(sprite)
		leg.reverse()
		_bones.append(leg)
	plant()
	visible = false

## Лапы — прямо под креплением ножек
func plant() -> void:
	_kick = -1.0
	for i in HIPS.size():
		_feet[i] = _ground(HIPS[i] + 18.0 * facing)
		_steps[i] = -1.0

# Точка на земле под этим местом рисунка лавки
func _ground(x: float) -> Vector2:
	var at := _visual.to_global(Vector2(x, 0.0))
	at.y = _visual.get_parent().to_global(Vector2(0.0, _rest_y)).y
	return at

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if walking:
		_walk(delta)
	elif _kick >= 0.0:
		_swing(delta)
	for i in HIPS.size():
		_pose(i)

func _walk(delta: float) -> void:
	for i in HIPS.size():
		if _steps[i] >= 0.0:
			_steps[i] += delta / STEP_TIME
			if _steps[i] >= 1.0:
				_steps[i] = -1.0
				_feet[i] = _to[i]
				stomped.emit(_feet[i])
			else:
				var k: float = _steps[i]
				_feet[i] = _from[i].lerp(_to[i], k) + Vector2(0.0, -sin(k * PI) * STEP_UP * _visual.scale.y)
			continue
		var other: int = 1 - i
		var hip := _ground(HIPS[i])
		var behind: float = (hip.x - _feet[i].x) * facing
		if _steps[other] < 0.0 and behind > STRIDE * 0.35 * _visual.scale.x:
			_steps[i] = 0.0
			_from[i] = _feet[i]
			_to[i] = _ground(HIPS[i] + STRIDE * 0.55 * facing)

## Пинок в эту сторону ближней ножкой
func kick(side: float) -> void:
	plant()
	facing = side
	_kick_leg = 0 if side < 0.0 else 1
	_kick = 0.0

func _swing(delta: float) -> void:
	var before := _kick
	_kick += delta / KICK_TIME
	var rest := _ground(HIPS[_kick_leg] + 18.0 * facing)
	var back := rest + Vector2(-34.0 * facing, -40.0)
	var middle := _ground(0.0)
	var hit := middle + Vector2(KICK_FAR * facing, -KICK_UP)
	if _kick < KICK_HIT * 0.7:
		_feet[_kick_leg] = rest.lerp(back, smoothstep(0.0, KICK_HIT * 0.6, _kick))
	elif _kick < KICK_HIT:
		_feet[_kick_leg] = back.lerp(hit, (_kick / KICK_HIT - 0.7) / 0.3)
	else:
		_feet[_kick_leg] = hit.lerp(rest, smoothstep(0.62, 1.0, _kick))
	if before < KICK_HIT and _kick >= KICK_HIT:
		kicked.emit(facing, hit)
	if _kick >= 1.0:
		_feet[_kick_leg] = rest
		_kick = -1.0
		stomped.emit(rest)

# Две косточки до лапы: колено (на самом деле пятка) смотрит назад, как у курицы
func _pose(i: int) -> void:
	var hip := Vector2(HIPS[i], HIP_Y)
	var ankle := to_local(_feet[i]) + Vector2(0.0, -SOLE)
	var reach := ankle - hip
	var length := clampf(reach.length(), absf(THIGH - SHANK) + 1.0, THIGH + SHANK - 0.5)
	var bend := acos(clampf((THIGH * THIGH + length * length - SHANK * SHANK) / (2.0 * THIGH * length), -1.0, 1.0))
	var base := reach.angle()
	var knee := hip + Vector2.from_angle(base + bend) * THIGH
	var other := hip + Vector2.from_angle(base - bend) * THIGH
	if (other.x - knee.x) * facing < 0.0:
		knee = other
	ankle = hip + reach.normalized() * length
	var bones: Array = _bones[i]
	bones[0].position = hip
	bones[0].rotation = (knee - hip).angle() - PI / 2.0
	bones[1].position = knee
	bones[1].rotation = (ankle - knee).angle() - PI / 2.0
	bones[2].position = ankle
	bones[2].flip_h = facing < 0.0
	var toes := 0.0
	if _steps[i] >= 0.0:
		toes = -0.35 * sin(_steps[i] * PI)  # в шаге пальцы задираются
	if _kick >= 0.0 and i == _kick_leg:
		toes = -0.75 * sin(_kick * PI)
	toes += wiggle * 0.12 * sin(_time * 22.0 + i * 2.0)
	bones[2].rotation = toes * facing
	bones[2].offset.x = -PIVOTS["foot"].x / PX if facing > 0.0 else -(bones[2].texture.get_width() - PIVOTS["foot"].x / PX)
