class_name Spray
extends Node2D
## Горсть частиц одним узлом: искры, пыль, брызги, угли, споры. Рисуются кодом, без картинок.

enum {LINE, DOT, SHARD}

# speed, size, life — от и до; drag — торможение; glow — светится и ночью
const SPARKS := {"shape": LINE, "colors": [Color(1.0, 0.95, 0.7), Color(1.0, 0.75, 0.25), Color(1.0, 0.5, 0.15)],
	"speed": [180.0, 620.0], "spread": 0.75, "size": [1.5, 3.5], "life": [0.15, 0.45], "gravity": 700.0, "drag": 3.5, "glow": true}
const BLADE := {"shape": LINE, "colors": [Color(0.8, 1.0, 0.65), Color(0.45, 1.0, 0.45), Color(0.25, 0.85, 0.4)],
	"speed": [70.0, 260.0], "spread": 0.9, "size": [1.0, 2.2], "life": [0.12, 0.32], "gravity": 600.0, "drag": 2.5, "glow": true}
const EMBERS := {"shape": DOT, "colors": [Color(1.0, 0.8, 0.35), Color(1.0, 0.5, 0.15), Color(0.9, 0.25, 0.1)],
	"speed": [120.0, 560.0], "spread": 1.5, "size": [2.0, 6.0], "life": [0.35, 0.95], "gravity": 650.0, "drag": 1.6, "glow": true}
const DUST := {"shape": DOT, "colors": [Color(0.62, 0.6, 0.55, 0.45), Color(0.45, 0.45, 0.45, 0.4)],
	"speed": [20.0, 130.0], "spread": 1.5, "size": [4.0, 11.0], "life": [0.3, 0.8], "gravity": -30.0, "drag": 3.0, "glow": false}
const BLOOD := {"shape": DOT, "colors": [Color(0.85, 0.1, 0.1), Color(0.6, 0.04, 0.08)],
	"speed": [100.0, 400.0], "spread": 0.8, "size": [1.5, 4.5], "life": [0.3, 0.75], "gravity": 900.0, "drag": 1.0, "glow": false}
const BONES := {"shape": SHARD, "colors": [Color(0.92, 0.9, 0.8), Color(0.75, 0.72, 0.62)],
	"speed": [120.0, 420.0], "spread": 0.9, "size": [2.0, 5.0], "life": [0.4, 1.0], "gravity": 950.0, "drag": 0.6, "glow": false}
const SPORES := {"shape": DOT, "colors": [Color(0.4, 0.75, 1.0, 0.8), Color(0.75, 0.95, 1.0, 0.8), Color(0.85, 0.35, 0.35, 0.8)],
	"speed": [50.0, 260.0], "spread": 1.4, "size": [1.5, 4.5], "life": [0.5, 1.3], "gravity": 60.0, "drag": 2.6, "glow": true}
const WOOD := {"shape": SHARD, "colors": [Color(0.45, 0.3, 0.18), Color(0.3, 0.2, 0.12), Color(0.35, 0.95, 0.45)],
	"speed": [120.0, 440.0], "spread": 1.0, "size": [2.5, 6.5], "life": [0.4, 1.0], "gravity": 950.0, "drag": 0.6, "glow": false}
const STONES := {"shape": SHARD, "colors": [Color(0.4, 0.38, 0.36), Color(0.25, 0.22, 0.2), Color(0.3, 0.42, 0.25)],
	"speed": [160.0, 560.0], "spread": 0.8, "size": [3.0, 8.0], "life": [0.5, 1.2], "gravity": 1100.0, "drag": 0.4, "glow": false}
const SOULS := {"shape": DOT, "colors": [Color(0.7, 0.4, 1.0, 0.9), Color(0.9, 0.75, 1.0, 0.9), Color(0.4, 0.3, 1.0, 0.8)],
	"speed": [30.0, 150.0], "spread": 0.9, "size": [1.5, 4.0], "life": [0.6, 1.5], "gravity": -130.0, "drag": 1.2, "glow": true}
const GOO := {"shape": DOT, "colors": [Color(0.45, 0.85, 0.3), Color(0.2, 0.45, 0.15)],
	"speed": [60.0, 260.0], "spread": 1.4, "size": [1.5, 4.0], "life": [0.25, 0.6], "gravity": 800.0, "drag": 1.0, "glow": true}

const MAX_PARTICLES := 500    # на всю игру: больше глаз не различит, а кадры просядут

static var _alive: int = 0

var _kind: Dictionary
var _items: Array = []        # [место, скорость, размер, возраст, жизнь, цвет, поворот]
var _counted: int = 0

static func burst(stage: Node, at: Vector2, kind: Dictionary, count: int, dir: Vector2, color: Color = Color.TRANSPARENT) -> void:
	count = mini(count, MAX_PARTICLES - _alive)
	if stage == null or count <= 0:
		return
	var spray := Spray.new()
	spray._kind = kind
	for i in count:
		var tint: Color = kind.colors.pick_random()
		if color.a > 0.0:
			tint = color.lerp(tint, 0.35)
		var fly := dir.angle() + randfn(0.0, kind.spread * 0.6)
		spray._items.append([Vector2.ZERO, Vector2.from_angle(fly) * randf_range(kind.speed[0], kind.speed[1]),
			randf_range(kind.size[0], kind.size[1]), 0.0, randf_range(kind.life[0], kind.life[1]), tint, randf() * TAU])
	if kind.glow:
		var glow := CanvasItemMaterial.new()
		glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		spray.material = glow
	spray.z_index = 12  # поверх травы переднего плана
	stage.add_child(spray)
	spray.global_position = at

func _enter_tree() -> void:
	_counted = _items.size()
	_alive += _counted

func _exit_tree() -> void:
	_alive -= _counted

func _process(delta: float) -> void:
	var floor_y := Gib.GROUND - global_position.y
	var living := false
	for item in _items:
		item[3] += delta
		if item[3] >= item[4]:
			continue
		living = true
		var speed: Vector2 = item[1] * maxf(1.0 - _kind.drag * delta, 0.0)
		speed.y += _kind.gravity * delta
		var place: Vector2 = item[0] + speed * delta
		if place.y > floor_y and speed.y > 0.0:  # отскок от земли
			place.y = floor_y
			speed = Vector2(speed.x * 0.5, -speed.y * 0.35)
		item[0] = place
		item[1] = speed
	if not living:
		queue_free()
	queue_redraw()

func _draw() -> void:
	for item in _items:
		var left: float = 1.0 - item[3] / item[4]
		if left <= 0.0:
			continue
		var place: Vector2 = item[0]
		var size: float = item[2]
		var color := Color(item[5], item[5].a * minf(left * 2.0, 1.0))
		match _kind.shape:
			LINE:
				draw_line(place, place - item[1] * 0.035 * left, color, size * left)
			DOT:
				draw_circle(place, size * (0.4 + 0.6 * left), color)
			SHARD:
				var along := Vector2.from_angle(item[6] + item[3] * 14.0) * size
				draw_line(place - along, place + along, color, size * 0.7)
