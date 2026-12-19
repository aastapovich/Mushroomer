class_name EdgeWarning
extends Control
## Герой ушёл на край леса, вокруг темнеет: напоминаем вернуться и показываем куда.

const TEXT := "Вернись на поле боя!"
const SUBTEXT := "Не бросай лавочника одного..."
const GOLD := Color(1.0, 0.85, 0.4)

var _side: float = 1.0   # куда идти: -1 — налево, 1 — направо
var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modulate.a = 0.0
	_add_label(TEXT, 44, GOLD, 250.0)
	_add_label(SUBTEXT, 24, Color(0.85, 0.9, 0.95), 312.0)

func _add_label(text: String, font_size: int, color: Color, y: float) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.position.y = y

## darkness — насколько стемнело, 0..1; side — в какой стороне лавка
func update_warning(darkness: float, side: float) -> void:
	modulate.a = smoothstep(0.1, 0.5, darkness)
	_side = side

func _process(delta: float) -> void:
	if modulate.a <= 0.0:
		return
	_time += delta
	queue_redraw()

# Стрелка под надписью качается в нужную сторону
func _draw() -> void:
	var at := Vector2(size.x / 2.0 + _side * sin(_time * 5.0) * 14.0, 410.0)
	var shape := PackedVector2Array()
	for point in [Vector2(-70, -14), Vector2(10, -14), Vector2(10, -40), Vector2(70, 0), Vector2(10, 40), Vector2(10, 14), Vector2(-70, 14)]:
		shape.append(at + Vector2(point.x * _side, point.y))
	draw_colored_polygon(shape, GOLD)
	shape.append(shape[0])
	draw_polyline(shape, Color(0.25, 0.15, 0.02), 4.0, true)
