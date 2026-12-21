class_name Wood
extends RefCounted
## Общий вид меню и сообщений: доски, резные буквы, свитки. Картинки лежат в UI/Wood/art,
## рисует их tools/menu/wood_generator.py. Цвета и шрифты меняются здесь сразу для всех экранов.

const TITLE_FONT := preload("res://UI/Wood/fonts/RuslanDisplay-Regular.ttf")
const TEXT_FONT := preload("res://UI/Wood/fonts/Kurale-Regular.ttf")
const GOLD_SHADER := preload("res://UI/Wood/gold.gdshader")

const GOLD := Color(1.0, 0.79, 0.36)         ## резные буквы
const CREAM := Color(0.97, 0.91, 0.78)       ## спокойный текст на досках
const INK := Color(0.23, 0.13, 0.06)         ## чернила на свитке
const RED_INK := Color(0.6, 0.12, 0.05)      ## выделенное на свитке
const DARK := Color(0.07, 0.04, 0.03)        ## обводка букв
const FIRE := Color(1.0, 0.6, 0.22)          ## свет фонарей и выбранной доски
const SHADE := Color(0.02, 0.04, 0.07, 0.72) ## затемнение под меню

const DETAIL := 2.0   # картинки вдвое крупнее, чем на экране
const PAD := 48.0     # поля картинок с тенью, в их пикселях

static var _art := {}
static var _gold := {}

static func art(name: String) -> Texture2D:
	if not _art.has(name):
		_art[name] = load("res://UI/Wood/art/%s.png" % name)
	return _art[name]

## Перелив для букв такого размера. Один на все надписи этого размера
static func gold(letter_size: int) -> ShaderMaterial:
	if not _gold.has(letter_size):
		var material := ShaderMaterial.new()
		material.shader = GOLD_SHADER
		material.set_shader_parameter("cap", letter_size * 0.5)
		_gold[letter_size] = material
	return _gold[letter_size]

## Доска или бревно любого размера: концы не тянутся, растёт только середина
static func board(item: CanvasItem, name: String, center: Vector2, size: Vector2, tilt := 0.0, tint := Color.WHITE) -> void:
	var texture := art(name)
	var full := texture.get_size()
	var zoom := size.y / (full.y - PAD * 2.0)
	var width := size.x / zoom + PAD * 2.0
	var end := minf(PAD + 92.0, width / 2.0)
	item.draw_set_transform(center, tilt, Vector2(zoom, zoom))
	var at := Vector2(-width, -full.y) / 2.0
	item.draw_texture_rect_region(texture, Rect2(at, Vector2(end, full.y)), Rect2(0, 0, end, full.y), tint)
	item.draw_texture_rect_region(texture, Rect2(at.x + end, at.y, width - end * 2.0, full.y),
		Rect2(end, 0, full.x - end * 2.0, full.y), tint)
	item.draw_texture_rect_region(texture, Rect2(at.x + width - end, at.y, end, full.y),
		Rect2(full.x - end, 0, end, full.y), tint)
	item.draw_set_transform(Vector2.ZERO)

## Столб от вывески (top) до земли (bottom): стоит на корнях, лишний верх отрезан. Не хватило высоты — чуть вытянется
static func post(item: CanvasItem, name: String, top: Vector2, bottom: float) -> void:
	var texture := art(name)
	var full := texture.get_size()
	var tall := (bottom - top.y) * DETAIL
	var trunk := full.y - PAD * 2.0
	var cut := PAD + maxf(trunk - tall, 0.0)
	item.draw_set_transform(top, 0.0, Vector2(1.0, maxf(tall / trunk, 1.0)) / DETAIL)
	item.draw_texture_rect_region(texture, Rect2(-full.x / 2.0, 0.0, full.x, full.y - cut), Rect2(0.0, cut, full.x, full.y - cut))
	item.draw_set_transform(Vector2.ZERO)

## Перекладина длиной length: левая и правая половины идут от кривых концов к середине, стык прячется под вывеской
static func beam(item: CanvasItem, center: Vector2, length: float, tilt: float) -> void:
	var full := art("beam_0").get_size()
	var half := minf(length + PAD, full.x - PAD)  # половина на экране — это вся длина в точках картинки
	var stretch := maxf((length + PAD) / half, 1.0)
	item.draw_set_transform(center, tilt, Vector2(stretch, 1.0) / DETAIL)
	item.draw_texture_rect_region(art("beam_0"), Rect2(-half, -full.y / 2.0, half, full.y), Rect2(0.0, 0.0, half, full.y))
	item.draw_texture_rect_region(art("beam_1"), Rect2(0.0, -full.y / 2.0, half, full.y), Rect2(full.x - half, 0.0, half, full.y))
	item.draw_set_transform(Vector2.ZERO)

## Картинка целиком: center — где её середина
static func picture(item: CanvasItem, name: String, center: Vector2, zoom := 1.0, tilt := 0.0, tint := Color.WHITE) -> void:
	var texture := art(name)
	item.draw_set_transform(center, tilt, Vector2(zoom, zoom) / DETAIL)
	item.draw_texture(texture, -texture.get_size() / 2.0, tint)
	item.draw_set_transform(Vector2.ZERO)

static func glow(item: CanvasItem, center: Vector2, size: Vector2, color: Color) -> void:
	# От угла, а не от середины: иначе в кнопках свет попадёт под перелив букв
	item.draw_set_transform(center - size / 2.0)
	item.draw_texture_rect(art("glow"), Rect2(Vector2.ZERO, size), false, color)
	item.draw_set_transform(Vector2.ZERO)

static func rope(item: CanvasItem, from: Vector2, to: Vector2) -> void:
	var texture := art("rope")
	var length := minf(from.distance_to(to) * DETAIL, texture.get_width())
	item.draw_set_transform(from, (to - from).angle(), Vector2.ONE / DETAIL)
	item.draw_texture_rect_region(texture, Rect2(0, -texture.get_height() / 2.0, length, texture.get_height()),
		Rect2(0, 0, length, texture.get_height()))
	item.draw_set_transform(Vector2.ZERO)

## Экран в лесу: затемнение, столбы с фонарями, вывеска. Возвращает столбик, куда класть доски.
static func screen(parent: Node, title: String, gap := 14, shade := SHADE) -> VBoxContainer:
	var dark := ColorRect.new()
	dark.color = shade
	parent.add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sign := WoodSign.new()
	parent.add_child(sign)
	var center := CenterContainer.new()
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	center.add_child(box)
	var head := WoodLabel.new()
	head.name = "Title"
	head.letter_size = 46
	head.on_board = true
	head.tilt = -1.3
	head.text = title
	box.add_child(head)
	sign.setup(head, box)
	return box

## Спокойная надпись без доски
static func text(parent: Node, words: String, font_size: int, color := CREAM) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

static func button(parent: Node, words: String, letter_size := 30, smallest := Vector2(210, 50)) -> WoodButton:
	var board := WoodButton.new()
	board.letter_size = letter_size
	board.text = words
	board.custom_minimum_size = smallest
	parent.add_child(board)
	return board
