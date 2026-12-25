class_name HutKick
extends Node
## Сытая избушка ночью стоит на курьих ножках и пинает скелетов, которые подошли к лавке.
## Сытой её делает morning_treat.gd. Уходит на свист Яги — не пинает (hut_walk.gd).

const LIFT := 125.0            # ниже, чем в походе: лавочнику ещё торговать
const NEAR := 70.0             # ближе не пнуть: стоит под полом
const REACH := 235.0
const PUSH := Vector2(560.0, -430.0)
const RISE := 0.9

var game: Node                 # swamp.gd
var fed: bool = false
var up: bool = false
var _rest: float = 0.0
var _rising: float = 0.0
var _time: float = 0.0
var _legs: ChickenLegs

func _ready() -> void:
	_legs = Signals.shop.legs
	_legs.kicked.connect(_on_kicked)

func _process(delta: float) -> void:
	if game.hut.away():        # встала и пошла: дальше ею правит HutWalk
		up = false
		return
	var wanted: bool = fed and not (game.cutscene or game._defeated) and (game.deep_night() or up and _nearest(900.0) != null)
	if wanted != up:
		up = wanted
		if up:
			_rising = RISE
			_rest = RISE + 0.3
			Signals.shop.stand_up(RISE, LIFT)
		else:
			Signals.shop.sit_down()
	if not up:
		return
	_time += delta
	_rising -= delta
	if _rising > 0.0:
		return
	_legs.lift = LIFT + sin(_time * 2.2) * 4.0
	_rest -= delta
	var enemy := _nearest(REACH - 15.0)
	if _rest > 0.0 or enemy == null:
		return
	_rest = Balance.HUT_KICK_REST
	Sounds.play("Лавка_скрип", Signals.shop.global_position, 0.05, 1.25)
	_legs.kick(signf(enemy.global_position.x - Signals.shop.global_position.x))

## На кого смотрит глаз
func watching() -> Vector2:
	var enemy := _nearest(1500.0)
	return enemy.global_position if enemy else Signals.player.global_position

func _nearest(reach: float) -> Node2D:
	var found: Node2D = null
	for mob in get_tree().get_nodes_in_group("skeletons"):
		var gap := _gap(mob)
		if mob.alive and gap > NEAR and gap < reach:
			reach = gap
			found = mob
	return found

func _gap(mob: Node2D) -> float:
	return absf(mob.global_position.x - Signals.shop.global_position.x)

# Лапа долетела: всем, кто с этой стороны рядом
func _on_kicked(side: float, at: Vector2) -> void:
	var hit := false
	for mob in get_tree().get_nodes_in_group("skeletons"):
		if mob.alive and signf(mob.global_position.x - Signals.shop.global_position.x) == side and _gap(mob) > NEAR and _gap(mob) < REACH + 25.0:
			hit = true
			mob.knock(Vector2(side * PUSH.x, PUSH.y))
			mob.take_damage(Balance.HUT_KICK)
	if hit:
		Sounds.play("Глухой_удар", at, 0.05, 1.1)
		Juice.spray(at, Spray.DUST, 10, Vector2(side, -0.6))
		Juice.shake_at(at, 0.18)
