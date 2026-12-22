class_name AdminMark
extends Label
## Строчка в нижнем углу: числа изменены в админской панели или идёт проверка.
## В обычной игре пустая.

func _ready() -> void:
	add_theme_font_override("font", ThemeDB.fallback_font)
	add_theme_font_size_override("font_size", 15)
	add_theme_color_override("font_color", Color(1.0, 0.85, 0.4, 0.75))
	add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	add_theme_constant_override("outline_size", 5)
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_left = 12.0
	offset_bottom = -6.0

func _process(_delta: float) -> void:
	text = Tuning.mark()
