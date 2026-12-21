class_name WoodLabel
extends Label
## Резная надпись, при желании на своей доске. Пользоваться как обычной Label: текст,
## место и прозрачность те же, только размер букв задаёт letter_size, а цвет — tint.
## Вторая и следующие строки мельче первой.

const REST := 0.62   ## во сколько раз мельче строки после первой

@export var letter_size: int = 40:
	set(value):
		letter_size = value
		add_theme_font_size_override("font_size", value)
		if carved:
			material = Wood.gold(value)
@export var tint := Wood.GOLD:
	set(value):
		tint = value
		queue_redraw()
@export var on_board: bool = false:      ## нарисовать под надписью доску
	set(value):
		on_board = value
		_set_margins()
@export var carved: bool = true:         ## false — спокойные буквы без перелива
	set(value):
		carved = value
		add_theme_font_override("font", Wood.TITLE_FONT if value else Wood.TEXT_FONT)
		letter_size = letter_size
@export var max_width: float = 0.0       ## шире не бывает: длинная надпись мельчает. 0 — без предела
@export var tilt: float = 0.0            ## наклон в градусах
var caps: Array[int] = []                ## на какие буквы надеть шляпки мухомора
var vines: bool = false                  ## плющ по краям доски

var _lines: Array[WoodText] = []

func _init() -> void:
	# Свои буквы Label рисует невидимыми: она только держит место
	for color in ["font_color", "font_outline_color", "font_shadow_color"]:
		add_theme_color_override(color, Color.TRANSPARENT)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	carved = true
	_set_margins()

func _set_margins() -> void:
	var style := StyleBoxEmpty.new()
	if on_board:
		style.content_margin_left = 62.0
		style.content_margin_right = 62.0
		style.content_margin_top = 18.0
		style.content_margin_bottom = 18.0
	add_theme_stylebox_override("normal", style)

## Доска под надписью в координатах самой надписи
func board_rect() -> Rect2:
	var area := _write()
	var wide := area.x + letter_size * 1.2 + 64.0
	var high := area.y + letter_size * 0.62 + 12.0
	return Rect2((size - Vector2(wide, high)) / 2.0, Vector2(wide, high))

# Собирает строки, возвращает ширину и высоту букв
func _write() -> Vector2:
	var parts := atr(text).split("\n")
	_lines.resize(parts.size())
	var zoom := 1.0
	var area := Vector2.ZERO
	for attempt in 2:  # не влезло — второй раз мельче
		area = Vector2.ZERO
		for i in parts.size():
			if _lines[i] == null:
				_lines[i] = WoodText.new()
			var height := letter_size * zoom * (REST if i > 0 else 1.0)
			_lines[i].write(parts[i], int(height), carved)
			area.x = maxf(area.x, _lines[i].width)
			area.y += height * (0.5 if i == 0 else 1.15)
		if max_width <= 0.0 or area.x <= max_width:
			break
		zoom = max_width / area.x
	return area

func _draw() -> void:
	if text == "":
		return
	var area := _write()
	var turn := deg_to_rad(tilt)
	if on_board:
		var rect := board_rect()
		Wood.board(self, "title" if rect.size.y > 60.0 else "long_1", size / 2.0, rect.size, turn)
		if vines:
			for side in [-1.0, 1.0]:
				Wood.picture(self, "vine_1", size / 2.0 + Vector2(side * (rect.size.x / 2.0 - 22.0), 14.0))
	var y := -area.y / 2.0
	for i in _lines.size():
		var height := _lines[i].letter_height()
		y += height * (0.25 if i == 0 else 0.85)
		_lines[i].draw(self, size / 2.0 + Vector2(0, y).rotated(turn), tint, turn)
		y += height * (0.25 if i == 0 else 0.3)
	if not caps.is_empty():
		for at in _lines[0].letter_spots(caps):
			var spot: Vector2 = at[0]
			Wood.picture(self, "cap", size / 2.0 + spot.rotated(turn), at[1], turn + at[2])
