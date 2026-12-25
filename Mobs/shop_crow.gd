class_name ShopCrow
extends Crow
## Ворона, которой приглянулась лавка: кружит над крышей и срывает шляпу у того, кто пришёл торговать.
## Коряги у неё нет. С добычей не улетает: кружит дальше и дразнится — проносится у самого носа. Тут её и сбивают, с одного удара.

const ROUND := Vector2(270.0, 38.0)    # размах круга
const HIGH := 318.0            # на какой высоте кружит: над самой крышей
const TURN := 0.8              # как быстро кружит
const NEAR := 430.0            # на столько от лавки достаёт
const SWOOP := 2.1             # сколько длится пролёт мимо носа

var _angle: float = randf() * TAU

func nest() -> Vector2:
	return Vector2(Signals.shop.global_position.x + cos(_angle) * ROUND.x, HIGH + sin(_angle) * ROUND.y)

func _next(new_step: Step) -> void:
	super._next(new_step)
	rig.flying = true
	z_index = 6

func _physics_process(delta: float) -> void:
	if game.cutscene or game.chasing or not is_instance_valid(Signals.shop):
		leave()
	if step in [Step.COME, Step.SIT, Step.BACK]:
		_angle += TURN * delta
	super._physics_process(delta)

# Вместо коряги — круг над крышей
func _sit(hero: Node2D, delta: float) -> void:
	var way := nest() - global_position
	global_position += way
	_lean(way)
	rig.cawing = false
	if _swatted(hero):             # допрыгнул и достал
		return
	if absf(hero.global_position.x - Signals.shop.global_position.x) > NEAR:
		return
	if has_hat:
		if _time > TEASE and absf(cos(_angle)) > 0.75 and hero.alive:
			_tease(hero)
		return
	_rest -= delta
	if _rest <= 0.0 and _dares(hero):
		_caw()

func _reaches(_hero: Node2D) -> bool:
	return true

# Зависла, каркает и целится
func _warn(hero: Node2D) -> void:
	rig.tilt = lerpf(rig.tilt, 0.0, 0.2)
	super._warn(hero)

# ─── Дразнится ───────────────────────────────────────────────────────────────

func _tease(hero: Node2D) -> void:
	Sounds.play("Ворона_1", global_position, 0.05, 1.12)
	_from = global_position
	_to = hero.rig.hat_at()
	_flight = SWOOP
	_angle = PI - _angle           # вынырнет на другой стороне круга
	_next(Step.TAUNT)

# Через голову героя, так что шляпа почти задевает нос, и снова наверх
func _swoop(hero: Node2D) -> void:
	var k := minf(_time / _flight, 1.0)
	if k < 0.35:
		_to = hero.rig.hat_at()
	rig.cawing = k < 0.4
	var far := nest()
	var low := (_to + Vector2(0, -26)) * 2.0 - (_from + far) * 0.5
	var before := global_position
	global_position = _from.lerp(low, k).lerp(low.lerp(far, k), k)
	_lean(global_position - before)
	if not _swatted(hero) and k == 1.0:
		_next(Step.SIT)

# В воздухе хватает одного удара
func take_damage(amount: int) -> void:
	_hits = HITS
	super.take_damage(amount)
