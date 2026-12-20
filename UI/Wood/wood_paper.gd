class_name WoodPaper
extends PanelContainer
## Свиток для длинного текста: писать на нём чернилами Wood.INK.

const EDGE := 128.0   # край картинки, который не растягивается, в её пикселях

func _init() -> void:
	var style := StyleBoxEmpty.new()
	style.set_content_margin_all(34.0)
	style.content_margin_left = 52.0
	style.content_margin_right = 52.0
	add_theme_stylebox_override("panel", style)

func _draw() -> void:
	var texture := Wood.art("paper")
	var full := texture.get_size()
	var target := size * Wood.DETAIL + Vector2.ONE * Wood.PAD * 2.0
	draw_set_transform(-Vector2.ONE * Wood.PAD / Wood.DETAIL, 0.0, Vector2.ONE / Wood.DETAIL)
	var from_x := [0.0, EDGE, full.x - EDGE, full.x]
	var from_y := [0.0, EDGE, full.y - EDGE, full.y]
	var to_x := [0.0, EDGE, target.x - EDGE, target.x]
	var to_y := [0.0, EDGE, target.y - EDGE, target.y]
	for i in 3:
		for k in 3:
			draw_texture_rect_region(texture,
				Rect2(to_x[i], to_y[k], to_x[i + 1] - to_x[i], to_y[k + 1] - to_y[k]),
				Rect2(from_x[i], from_y[k], from_x[i + 1] - from_x[i], from_y[k + 1] - from_y[k]))
	draw_set_transform(Vector2.ZERO)
