class_name YagaFlask
extends Node2D
## Склянка Бабы-яги: летит по дуге в круг на земле и разбивается.
## poison — облако газа, sleep — ступор, fire — огонь. От огня и ступора спасают подкат и корзина.

const KINDS := ["poison", "sleep", "fire"]
const COLORS := {"poison": Color(0.46, 0.85, 0.33), "sleep": Color(0.63, 0.41, 0.86), "fire": Color(0.94, 0.55, 0.2)}
const RADIUS := {"poison": 110.0, "sleep": 78.0, "fire": 88.0}
const DAZE := 1.2
const ARC := 90.0

var burn: int = 20             ## Урон огня
var kind: String = "poison"
var _from: Vector2
var _to: Vector2
var _time: float = 0.0
var _flight: float = 1.0

static func toss(parent: Node, from: Vector2, x: float, what: String, fire_damage: int) -> YagaFlask:
	var flask := YagaFlask.new()
	flask.kind = what
	flask.burn = fire_damage
	flask._from = from
	flask._to = Vector2(x, Gib.GROUND - 3.0)
	flask._flight = clampf(from.distance_to(flask._to) / 420.0, 0.75, 1.15)
	parent.add_child(flask)
	flask.global_position = from
	Juice.ground(GroundFx.WARNING, flask._to, RADIUS[what], COLORS[what], flask._flight)
	return flask

func _ready() -> void:
	add_to_group("yaga_flasks")
	z_index = 12
	var picture := Sprite2D.new()
	picture.texture = load(YagaRig.ART % ("flask_" + kind))
	picture.scale = Vector2.ONE * 0.42
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	picture.material = glow
	add_child(picture)

func _physics_process(delta: float) -> void:
	_time += delta
	var k := minf(_time / _flight, 1.0)
	global_position = Vector2(lerpf(_from.x, _to.x, k), lerpf(_from.y, _to.y, k * k) - sin(k * PI) * ARC * 0.5)
	rotation += delta * 9.0 * signf(_to.x - _from.x + 0.01)
	if k == 1.0:
		_break()

func _break() -> void:
	set_physics_process(false)
	Sounds.play("Яга_склянка", _to, 0.08)
	Juice.spray(_to, Spray.SPARKS, 18, Vector2.UP, COLORS[kind])
	Juice.ground(GroundFx.WAVE, _to, RADIUS[kind], COLORS[kind], 0.4)
	var hero = Signals.player
	var near: bool = is_instance_valid(hero) and hero.alive and absf(hero.global_position.x - _to.x) <= RADIUS[kind]
	match kind:
		"poison":
			GasCloud.release(get_parent(), _to, RADIUS[kind])
		"sleep":
			Juice.ground(GroundFx.RUNES, _to, RADIUS[kind], COLORS[kind], 0.9)
			if near:
				hero.daze(DAZE)
		"fire":
			Juice.explosion(_to + Vector2(0, -20), 0.45)
			if near:
				hero.take_damage(burn, _to.x)
	queue_free()
