class_name Fireflies
extends Control
## Светлячки: медленно кружат и мерцают.

const COUNT := 34
const COLOR := Color(0.75, 1.0, 0.5)

var _time: float = 0.0
var _flies: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in COUNT:
		_flies.append({"at": Vector2(randf(), randf_range(0.2, 0.92)), "size": randf_range(14.0, 34.0),
			"speed": randf_range(0.15, 0.5), "phase": randf() * TAU})

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	for fly in _flies:
		var t: float = _time * fly["speed"] + fly["phase"]
		var at: Vector2 = fly["at"] * size + Vector2(sin(t) * 46.0 + sin(t * 2.3) * 14.0, cos(t * 1.4) * 26.0)
		var light := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * 4.0), 2.0)
		Wood.glow(self, at, Vector2.ONE * fly["size"], Color(COLOR, 0.55 * light))
		draw_circle(at, fly["size"] * 0.055, Color(0.94, 1.0, 0.78, light), true, -1.0, true)
