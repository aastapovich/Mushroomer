class_name LostHat
extends Sprite2D
## Шляпа летит на голову Лукьяну: из лап сбитой вороны или от лавочника

const TIME := 0.8
const WIDE := 46.0

var _from: Vector2
var _age: float = 0.0

static func toss(parent: Node, from: Vector2) -> LostHat:
	var lost := LostHat.new()
	lost._from = from
	lost.position = from
	parent.add_child(lost)
	return lost

func _ready() -> void:
	add_to_group("lost_hats")
	texture = CrowRig.HAT
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 13
	scale = Vector2.ONE * WIDE / texture.get_width()

func _process(delta: float) -> void:
	var hero = Signals.player
	if not is_instance_valid(hero):
		queue_free()
		return
	_age += delta
	var k := minf(_age / TIME, 1.0)
	global_position = _from.lerp(hero.rig.hat_at(), k * k) + Vector2(0, -70.0 * sin(k * PI))
	rotation = (1.0 - k) * 9.0
	if k == 1.0:
		hero.put_hat(true)
		Juice.squash(hero.rig, 0.0, 0.14)
		Sounds.play("Корзина", global_position, 0.05, 1.3)
		queue_free()
