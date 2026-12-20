class_name WoodText
extends RefCounted
## Одна строка резных букв: каждая чуть повёрнута и сдвинута, с тёмной обводкой и тенью.
## Рисуется по буквам внутри чужого _draw().

var width: float = 0.0
var _key: String = ""
var _line := TextLine.new()
var _glyphs: Array = []
var _size: int = 0
var _carved: bool = true

## Можно звать каждый кадр: строка собирается заново, только если изменилась
func write(text: String, size: int, carved := true) -> void:
	var key := "%s|%d|%s" % [text, size, carved]
	if key == _key:
		return
	_key = key
	_size = size
	_carved = carved
	_line.clear()
	_line.add_string(text, Wood.TITLE_FONT if carved else Wood.TEXT_FONT, size)
	_glyphs = TextServerManager.get_primary_interface().shaped_text_get_glyphs(_line.get_rid())
	var random := RandomNumberGenerator.new()
	random.seed = hash(text)
	width = 0.0
	for glyph in _glyphs:
		glyph["turn"] = deg_to_rad(random.randf_range(-4.0, 4.0)) if carved else 0.0
		glyph["jump"] = random.randf_range(-0.04, 0.04) * size if carved else 0.0
		glyph["x"] = width
		width += glyph["advance"] + (size * 0.04 if carved else 0.0)

## Середина строки — в точке center
func draw(item: CanvasItem, center: Vector2, color: Color, tilt := 0.0) -> void:
	var server := TextServerManager.get_primary_interface()
	var canvas := item.get_canvas_item()
	var base := Transform2D(tilt, center)
	var cap := _size * (0.5 if _carved else 0.62)
	var edge := maxi(roundi(_size * 0.2), 5)
	var dark := Color(Wood.DARK, color.a)
	var rim := Color(color.lerp(Color.WHITE, 0.75), color.a)
	# Тень, обводка, светлая кромка сверху, сама буква
	for layer in (4 if _carved else 2):
		for glyph in _glyphs:
			if not glyph["font_rid"].is_valid():
				continue
			var half: float = glyph["advance"] / 2.0
			item.draw_set_transform_matrix(base * Transform2D(glyph["turn"],
				Vector2(glyph["x"] + half - width / 2.0, cap / 2.0 + glyph["jump"])))
			var at: Vector2 = glyph["offset"] - Vector2(half, 0.0)
			var font: RID = glyph["font_rid"]
			var size: int = glyph["font_size"]
			var index: int = glyph["index"]
			# У цветных значков обводки нет, и красить их нельзя
			var painted := not _is_emoji(glyph, server)
			match layer:
				0:
					if _carved:
						server.font_draw_glyph_outline(font, canvas, size, edge, at + Vector2(0, _size * 0.06), index, dark)
					else:
						server.font_draw_glyph_outline(font, canvas, size, edge, at, index, dark)
				1:
					if _carved:
						server.font_draw_glyph_outline(font, canvas, size, edge, at, index, dark)
					else:
						server.font_draw_glyph(font, canvas, size, at, index, color if painted else Color(1, 1, 1, color.a))
				2:
					if painted:
						server.font_draw_glyph(font, canvas, size, at, index, rim)
				3:
					server.font_draw_glyph(font, canvas, size, at + Vector2(0, _size * 0.025 if painted else 0.0), index,
						color if painted else Color(1, 1, 1, color.a))
	item.draw_set_transform(Vector2.ZERO)

func letter_height() -> float:
	return _size

## Куда надеть шляпки: место, размер и наклон для букв с этими номерами
func letter_spots(letters: Array[int]) -> Array:
	var spots := []
	for i in letters:
		var glyph: Dictionary = _glyphs[i]
		var wide: float = glyph["advance"]
		var lean := 8.0 if spots.size() % 2 == 0 else -7.0
		spots.append([Vector2(glyph["x"] + wide / 2.0 - width / 2.0, glyph["jump"] - _size * 0.46),
			(wide + 10.0) / 38.0, deg_to_rad(lean)])
	return spots

func _is_emoji(glyph: Dictionary, server: TextServer) -> bool:
	return "emoji" in server.font_get_name(glyph["font_rid"]).to_lower()
